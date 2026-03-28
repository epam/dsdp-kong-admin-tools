-- Wrapper module to make 'sentinel' requireable
-- This loads the actual sentinel storage backend from resty.session.storage.sentinel
return require("resty.session.storage.sentinel")
