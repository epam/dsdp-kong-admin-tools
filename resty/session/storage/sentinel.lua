local setmetatable  = setmetatable
local tonumber      = tonumber
local concat        = table.concat
local sleep         = ngx.sleep
local null          = ngx.null
local var           = ngx.var

local UNLOCK = [[
if redis.call("GET", KEYS[1]) == ARGV[1] then
    return redis.call("DEL", KEYS[1])
else
    return 0
end
]]

local function enabled(value)
    if value == nil then return nil end
    return value == true or (value == "1" or value == "true" or value == "on")
end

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
        -- TLS options
        use_tls             = os.getenv("REDIS_USE_TLS") or config.use_tls or false,
        ssl_verify          = os.getenv("REDIS_SSL_VERIFY") or config.ssl_verify or false,
        ssl_cert            = os.getenv("REDIS_SSL_CERT") or config.ssl_cert or "/etc/redis/certs/client.crt",
        ssl_key             = os.getenv("REDIS_SSL_KEY") or config.ssl_key or "/etc/redis/certs/client.key",
        ssl_ca_cert         = os.getenv("REDIS_SSL_CA_CERT") or config.ssl_ca_cert or "/etc/redis/certs/ca.crt",
        redis               = nil
    }

    self.sc = require("resty.redis.connector").new({
        connect_timeout = self.connect_timeout,
        send_timeout = self.send_timeout,
        read_timeout = self.read_timeout,
        keepalive_timeout = self.keepalive_timeout
    })

    return setmetatable(self, storage)
end

function storage:connect()
    ngx.log(ngx.WARN, "storage:connect(), host:" .. self.sentinel_host .. ":" .. self.sentinel_port)
    local connect_opts = {
        url = "sentinel://" ..
              self.redis_auth_user .. ":" .. self.redis_auth_secret ..
              "@" .. self.sentinel_master_name .. ":" .. self.sentinel_role ..
              "/" .. self.sentinel_db,
        sentinels = {
            { host = self.sentinel_host, port = self.sentinel_port }
        }
    }

    if self.use_tls then
        connect_opts.ssl = true
        connect_opts.ssl_verify = self.ssl_verify
        connect_opts.ssl_server_name = self.sentinel_host
        connect_opts.ssl_cert = self.ssl_cert
        connect_opts.ssl_key = self.ssl_key
        connect_opts.ssl_ca_cert = self.ssl_ca_cert
        ngx.log(ngx.WARN, "TLS enabled for Redis Sentinel connection")
    else
        ngx.log(ngx.WARN, "TLS disabled for Redis Sentinel connection")
    end

    local sentinel, err = self.sc:connect(connect_opts)
    if not sentinel then
        ngx.log(ngx.ERR, "Failed to connect to Sentinel: ", err)
        return nil, err
    end

    ngx.log(ngx.WARN, "storage:connect() succeeded (TLS=" .. tostring(self.use_tls) .. ")")

    self.redis = sentinel
    return sentinel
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
