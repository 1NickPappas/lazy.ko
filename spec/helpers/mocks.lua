--- Mock helper — pre-loads fake KOReader modules into package.loaded
--- so that plugin modules can be required without the KOReader runtime.

-- Add the plugin source directory to package.path
local root = debug.getinfo(1, "S").source:match("@(.*/)")
    or (arg and arg[0] and arg[0]:match("(.*/)" )) or "./"
-- Navigate from spec/helpers/ up to project root
root = root:gsub("spec/helpers/$", "")
package.path = root .. "lazyko.koplugin/?.lua;" .. package.path

-- rapidjson → lua-cjson adapter
local cjson = require("cjson")
package.loaded["rapidjson"] = {
    encode = function(data, opts)
        if opts and opts.pretty then
            return cjson.encode(data)
        end
        return cjson.encode(data)
    end,
    decode = function(str)
        return cjson.decode(str)
    end,
}

-- datastorage
package.loaded["datastorage"] = {
    getSettingsDir = function() return "/tmp/lazyko-test" end,
    getDataDir = function() return "/tmp/lazyko-test" end,
}

-- lfs mock with configurable attributes and directory listings
_G._mock_lfs_attributes = _G._mock_lfs_attributes or {}
_G._mock_lfs_dir = _G._mock_lfs_dir or {}

local mock_lfs = {
    attributes = function(path, field)
        local attr = _G._mock_lfs_attributes[path]
        if attr and field then
            return attr[field]
        end
        return attr
    end,
    dir = function(path)
        local entries = _G._mock_lfs_dir[path] or {}
        local i = 0
        return function()
            i = i + 1
            return entries[i]
        end
    end,
    mkdir = function() return true end,
    rmdir = function() return true end,
}
package.loaded["libs/libkoreader-lfs"] = mock_lfs

-- ssl.https
package.loaded["ssl.https"] = {
    request = function() return nil, 0, {} end,
}

-- ltn12
package.loaded["ltn12"] = {
    sink = {
        table = function(t) return function() return true end end,
        file = function(f) return function() return true end end,
    },
    source = {
        string = function(s) return function() return nil end end,
    },
}

-- socketutil
package.loaded["socketutil"] = {
    LARGE_BLOCK_TIMEOUT = 30,
    LARGE_TOTAL_TIMEOUT = 300,
    set_timeout = function() end,
    reset_timeout = function() end,
}

-- ffi/archiver
package.loaded["ffi/archiver"] = {}

-- gettext
package.loaded["gettext"] = function(s) return s end

-- Reset mock state before each test file
local busted = require("busted")
busted.subscribe({ "test", "start" }, function()
    _G._mock_lfs_attributes = {}
    _G._mock_lfs_dir = {}
end)
