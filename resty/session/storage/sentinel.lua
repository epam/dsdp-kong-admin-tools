local setmetatable  = setmetatable
local tonumber      = tonumber
local concat        = table.concat
local sleep         = ngx.sleep
local null          = ngx.null
local var           = ngx.var
local resty_redis   = require "resty.redis"
local ngx_ssl       = require "ngx.ssl"

local UNLOCK = [[
if redis.call("GET", KEYS[1]) == ARGV[1] then
    return redis.call("DEL", KEYS[1])
else
    return 0
end
]]


-- Coerce a value (boolean, string, or nil) to true/false/nil.
-- Env vars arrive as strings; "false"/"0"/"off" must not be treated as truthy.
local function enabled(value)
    if value == nil then return nil end
    return value == true or (value == "1" or value == "true" or value == "on")
end

-- Read an env var and coerce it to boolean; fall back to a config field.
local function bool_opt(env_name, config_value)
    local env_val = os.getenv(env_name)
    if env_val ~= nil then
        return enabled(env_val)
    end
    return enabled(config_value) or false
end

-- ---------------------------------------------------------------------------
-- Helpers for the mTLS connection path
-- (lua-resty-redis-connector 0.11.0 does not support ssl_cert/ssl_key/
--  ssl_ca_cert — client cert auth requires sock:setclientcert() which must
--  be called on the raw socket before sslhandshake(), outside the connector)
-- ---------------------------------------------------------------------------

local function read_file(path)
    local f, err = io.open(path, "r")
    if not f then
        return nil, "cannot open " .. tostring(path) .. ": " .. (err or "unknown")
    end
    local data = f:read("*a")
    f:close()
    return data
end

-- Read one RESP line from socket; strips the trailing \r.
local function recv_line(sock)
    local line, err = sock:receive("*l")
    if not line then return nil, err end
    return line:gsub("\r$", "")
end

-- Read a RESP bulk string: $<len>\r\n<data>\r\n
local function recv_bulk(sock)
    local hdr, err = recv_line(sock)
    if not hdr then return nil, "bulk header: " .. (err or "unknown") end
    if hdr == "$-1" then return nil, "null bulk string" end
    local len = tonumber(hdr:sub(2))
    if not len then return nil, "invalid bulk header: " .. hdr end
    local data, err2 = sock:receive(len + 2)
    if not data then return nil, "bulk body: " .. (err2 or "unknown") end
    return data:sub(1, len)
end

-- Encode and send a RESP inline command over a raw socket.
local function send_cmd(sock, ...)
    local args = { ... }
    local buf  = { "*", #args, "\r\n" }
    for _, v in ipairs(args) do
        local s = tostring(v)
        buf[#buf + 1] = "$" .. #s .. "\r\n" .. s .. "\r\n"
    end
    local _, err = sock:send(concat(buf))
    if err then return nil, err end
    return true
end

-- ---------------------------------------------------------------------------

local function ifnil(value, default)
    if value == nil then
        return default
    end

    return enabled(value)
end

local storage = {}
storage.__index = storage

function storage.new(config)
    ngx.log(ngx.WARN, "sentinel storage:new()")

    -- Handle both old (session object) and new (config table) styles
    if config and config.sentinel then
        config = config.sentinel
    end

    local self = {
        prefix               = config.prefix or "sessions",
        uselocking           = ifnil(config.uselocking, true),
        spinlockwait         = tonumber(config.spinlockwait, 10) or 150,
        maxlockwait          = tonumber(config.maxlockwait, 10) or 30,
        connect_timeout      = tonumber(config.connect_timeout, 10) or 50,
        send_timeout         = tonumber(config.send_timeout, 10) or 5000,
        read_timeout         = tonumber(config.read_timeout, 10) or 5000,
        keepalive_timeout    = tonumber(config.keepalive_timeout,  10) or 30000,
        sentinel_host        = config.sentinel_host or "127.0.0.1",
        sentinel_port        = tonumber(config.sentinel_port, 10) or 26379,
        redis_auth_user      = os.getenv("REDIS_AUTH_USER") or config.redis_auth_user or "",
        redis_auth_secret    = os.getenv("REDIS_AUTH_SECRET") or config.redis_auth_secret or "",
        sentinel_master_name = config.sentinel_master_name or "mymaster",
        sentinel_role        = config.sentinel_role or "m",
        sentinel_db          = config.sentinel_db or "sessions",
        sentinel_config      = config,
        -- TLS: encrypt the transport and optionally verify the server certificate.
        use_tls              = bool_opt("REDIS_USE_TLS", config.use_tls),
        ssl_verify           = bool_opt("REDIS_SSL_VERIFY", config.ssl_verify),
        ssl_ca_cert          = os.getenv("REDIS_SSL_CA_CERT") or config.ssl_ca_cert or "/etc/redis/certs/ca.crt",
        -- mTLS: present a client certificate so Redis/Sentinel can authenticate Kong.
        -- Requires use_tls=true.  Client cert and key live in a dedicated secret
        -- (separate from the CA cert) so they can be rotated independently.
        use_mtls             = bool_opt("REDIS_USE_MTLS", config.use_mtls),
        ssl_cert             = os.getenv("REDIS_SSL_CERT") or config.ssl_cert or "/etc/redis/mtls/client.crt",
        ssl_key              = os.getenv("REDIS_SSL_KEY")  or config.ssl_key  or "/etc/redis/mtls/client.key",
        redis                = nil
    }

    self.sc = require("resty.redis.connector").new({
        connect_timeout = self.connect_timeout,
        send_timeout = self.send_timeout,
        read_timeout = self.read_timeout,
        keepalive_timeout = self.keepalive_timeout
    })

    return setmetatable(self, storage)
end

-- Standard (non-mTLS) connection path via lua-resty-redis-connector.
-- The connector v0.11.0 only supports: ssl, ssl_verify, ssl_server_name.
-- ssl_ca_cert / ssl_cert / ssl_key are NOT in its field schema and will
-- cause a hard error if passed — hence they are intentionally absent here.
function storage:connect()
    ngx.log(ngx.WARN, "storage:connect(), host:" .. self.sentinel_host .. ":" .. self.sentinel_port)
    
    -- mTLS requires setclientcert() on a raw socket — route to dedicated path.
    if self.use_tls and self.use_mtls then
        return self:connect_mtls()
    end

    local connect_opts = {
        url = "sentinel://" ..
              self.redis_auth_user .. ":" .. self.redis_auth_secret ..
              "@" .. self.sentinel_master_name .. ":" .. self.sentinel_role ..
              "/" .. self.sentinel_db,
        sentinels = {
            { host = self.sentinel_host, port = self.sentinel_port }
        },
    }

    if self.use_tls then
        connect_opts.ssl = true
        connect_opts.ssl_verify = self.ssl_verify
        connect_opts.ssl_server_name = self.sentinel_host
        ngx.log(ngx.WARN, "TLS (server-auth) enabled for Redis Sentinel connection")
    else
        ngx.log(ngx.WARN, "TLS disabled for Redis Sentinel connection")
    end

    local sentinel, err = self.sc:connect(connect_opts)
    if not sentinel then
        ngx.log(ngx.ERR, "Failed to connect to Sentinel: ", err)
        return nil, err
    end

    ngx.log(ngx.WARN, "storage:connect() succeeded (TLS=" .. tostring(self.use_tls) ..", mTLS=false)")

    self.redis = sentinel
    return sentinel
end

-- mTLS connection path.
--
-- lua-resty-redis-connector cannot do mTLS: client-cert auth requires
-- sock:setclientcert() on the raw TCP socket BEFORE sslhandshake(), and the
-- connector never exposes this hook (upstream issue #48).
--
-- This function therefore:
--   1. Parses the PEM cert/key once — reused for both Sentinel and master.
--   2. Queries Sentinel via a raw mTLS socket (setclientcert + sslhandshake)
--      to resolve the current Redis master address.  Sentinel itself runs with
--      tls-auth-clients yes and sends TLS alert 116 if no cert is presented.
--   3. Connects to the master with a second raw mTLS socket.
--   4. Injects the established socket into a resty.redis instance (via the
--      internal _sock field) so that all subsequent RESP operations use it.
function storage:connect_mtls()
    -- ---- Phase 1: Load client certificate and private key -----------------
    -- Done first because the SAME cert/key is required for BOTH the Sentinel
    -- discovery socket and the Redis master socket.  Sentinel has
    -- tls-auth-clients yes — it sends TLS alert 116 (certificate_required)
    -- and drops the connection if no client cert is presented during handshake.
    if not self.ssl_cert or self.ssl_cert == "" then
        return nil, "mTLS enabled but ssl_cert path is not configured"
    end
    if not self.ssl_key or self.ssl_key == "" then
        return nil, "mTLS enabled but ssl_key path is not configured"
    end

    local cert_pem, cerr = read_file(self.ssl_cert)
    if not cert_pem then return nil, "mTLS cert: " .. cerr end
    local key_pem, kerr = read_file(self.ssl_key)
    if not key_pem then return nil, "mTLS key: " .. kerr end

    local cert_obj, parse_err = ngx_ssl.parse_pem_cert(cert_pem)
    if not cert_obj then return nil, "mTLS parse cert: " .. (parse_err or "unknown") end
    local key_obj, parse_err2 = ngx_ssl.parse_pem_priv_key(key_pem)
    if not key_obj then return nil, "mTLS parse key: " .. (parse_err2 or "unknown") end

    -- ---- Phase 2: Sentinel discovery (WITH mTLS) --------------------------
    -- Sentinel requires the client certificate for its own listener too, so
    -- setclientcert() must be called before sslhandshake() here as well.
    local sen = ngx.socket.tcp()
    sen:settimeout(self.connect_timeout)

    local ok, err = sen:connect(self.sentinel_host, self.sentinel_port)
    if not ok then
        return nil, "sentinel TCP connect: " .. (err or "unknown")
    end

    ok, err = sen:setclientcert(cert_obj, key_obj)
    if not ok then
        sen:close()
        return nil, "sentinel setclientcert: " .. (err or "unknown")
    end

    ok, err = sen:sslhandshake(nil, self.sentinel_host, self.ssl_verify)
    if not ok then
        sen:close()
        return nil, "sentinel TLS handshake: " .. (err or "unknown")
    end

    -- AUTH to Sentinel when credentials are configured.
    if self.redis_auth_secret and self.redis_auth_secret ~= "" then
        local sent
        if self.redis_auth_user and self.redis_auth_user ~= "" then
            sent, err = send_cmd(sen, "AUTH", self.redis_auth_user, self.redis_auth_secret)
        else
            sent, err = send_cmd(sen, "AUTH", self.redis_auth_secret)
        end
        if not sent then
            sen:close()
            return nil, "sentinel AUTH send: " .. (err or "unknown")
        end
        local line = recv_line(sen)
        if not line then
            sen:close()
            return nil, "sentinel AUTH: no response"
        end
        if line:sub(1, 1) ~= "+" then
            sen:close()
            return nil, "sentinel AUTH failed: " .. line
        end
    end

    -- Ask Sentinel for master address.
    local sent
    sent, err = send_cmd(sen, "SENTINEL", "get-master-addr-by-name", self.sentinel_master_name)
    if not sent then
        sen:close()
        return nil, "sentinel cmd send: " .. (err or "unknown")
    end

    local hdr = recv_line(sen)
    if not hdr or hdr:sub(1, 1) ~= "*" then
        sen:close()
        return nil, "sentinel unexpected response: " .. (hdr or "nil")
    end

    local master_host, merr = recv_bulk(sen)
    local master_port_str, perr = recv_bulk(sen)
    sen:close()

    if not master_host then return nil, "sentinel host: " .. (merr or "unknown") end
    if not master_port_str then return nil, "sentinel port: " .. (perr or "unknown") end
    local master_port = tonumber(master_port_str)
    if not master_port then return nil, "sentinel port invalid: " .. master_port_str end

    ngx.log(ngx.INFO, "Sentinel discovered master: " .. master_host .. ":" .. master_port)

    -- ---- Phase 3: mTLS connection to Redis master -------------------------
    -- Reuse the cert_obj / key_obj already parsed in Phase 1.
    local sock = ngx.socket.tcp()
    sock:settimeout(self.connect_timeout)

    ok, err = sock:connect(master_host, master_port)
    if not ok then
        return nil, "Redis mTLS TCP connect: " .. (err or "unknown")
    end

    ok, err = sock:setclientcert(cert_obj, key_obj)
    if not ok then
        sock:close()
        return nil, "Redis mTLS setclientcert: " .. (err or "unknown")
    end

    ok, err = sock:sslhandshake(nil, master_host, self.ssl_verify)
    if not ok then
        sock:close()
        return nil, "Redis mTLS TLS handshake: " .. (err or "unknown")
    end

    -- ---- Phase 4: Wrap socket with resty.redis protocol -------------------
    -- Inject the established mTLS socket so resty.redis uses it for all
    -- subsequent send/receive operations without opening a new connection.
    local redis = resty_redis:new()
    redis._sock = sock

    if self.redis_auth_secret and self.redis_auth_secret ~= "" then
        local auth_ok, auth_err
        if self.redis_auth_user and self.redis_auth_user ~= "" then
            auth_ok, auth_err = redis:auth(self.redis_auth_user, self.redis_auth_secret)
        else
            auth_ok, auth_err = redis:auth(self.redis_auth_secret)
        end
        if not auth_ok then
            sock:close()
            return nil, "Redis mTLS AUTH: " .. (auth_err or "unknown")
        end
    end

    -- SELECT the configured database if numeric and non-zero.
    local db_num = tonumber(self.sentinel_db)
    if db_num and db_num > 0 then
        local sel_ok, sel_err = redis:select(db_num)
        if not sel_ok then
            sock:close()
            return nil, "Redis mTLS SELECT: " .. (sel_err or "unknown")
        end
    end

    ngx.log(ngx.WARN, "mTLS connection to Redis master " .. master_host .. ":" ..
            master_port .. " established (cert=" .. self.ssl_cert .. ")")

    self.redis = redis
    return redis
end

function storage:set_keepalive()
    ngx.log(ngx.WARN, "storage:set_keepalive()")
    if self.redis then
        return self.redis:set_keepalive(self.keepalive_timeout)
    end
end

function storage:key(id)
    return concat({ self.prefix, id }, ":" )
end

function storage:lock(key)
    ngx.log(ngx.WARN, "storage:lock(), key:" .. key)
    if not self.uselocking or self.locked then
        return true
    end

    if not self.token then
        self.token = var.request_id
    end

    local lock_key = concat({ key, "lock" }, "." )
    local lock_ttl = self.maxlockwait + 1
    local attempts = (1000 / self.spinlockwait) * self.maxlockwait
    local waittime = self.spinlockwait / 1000

    for _ = 1, attempts do
        local ok = self.redis:set(lock_key, self.token, "EX", lock_ttl, "NX")
        if ok ~= null then
            self.locked = true
            return true
        end
        sleep(waittime)
    end

    return false, "unable to acquire a session lock"
end

function storage:unlock(key)
    ngx.log(ngx.WARN, "storage:unlock(), key:" .. key)
    if not self.uselocking or not self.locked then
        return
    end

    local lock_key = concat({ key, "lock" }, "." )

    self.redis:eval(UNLOCK, 1, lock_key, self.token)
    self.locked = nil
end

-- resty.session 4.x API: get
function storage:get(cookie_name, key, current_time)
    ngx.log(ngx.WARN, "storage:get(), key:" .. key)
    local ok, err = self:connect()
    if not ok then
        return nil, err
    end

    local full_key = self:key(key)

    if self.uselocking then
        self:lock(full_key)
    end

    local data, err = self.redis:get(full_key)

    if not data or data == null then
        if self.uselocking then self:unlock(full_key) end
        self:set_keepalive()
        return nil, err
    end

    self:set_keepalive()
    return data
end

-- resty.session 4.x API: set
function storage:set(cookie_name, key, data, store_ttl, current_time, old_key, stale_ttl, store_metadata)
    ngx.log(ngx.WARN, "storage:set(), key:" .. key)
    local ok, err = self:connect()
    if not ok then
        return nil, err
    end

    local full_key = self:key(key)

    ok, err = self.redis:setex(full_key, store_ttl, data)

    if self.uselocking then
        self:unlock(full_key)
    end

    if old_key and stale_ttl and stale_ttl > 0 then
        local full_old_key = self:key(old_key)
        self.redis:expire(full_old_key, stale_ttl)
    end

    self:set_keepalive()
    return ok, err
end

-- resty.session 4.x API: delete
function storage:delete(cookie_name, key, timestamp, store_metadata)
    ngx.log(ngx.WARN, "storage:delete(), key:" .. key)
    local ok, err = self:connect()
    if not ok then
        return nil, err
    end

    local full_key = self:key(key)
    ok, err = self.redis:del(full_key)

    if self.uselocking then
        self:unlock(full_key)
    end

    self:set_keepalive()
    return ok, err
end

return storage
