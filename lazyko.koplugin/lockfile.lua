--[[--
Lockfile — JSON-based lock state for installed plugins.

@module koplugin.lockfile
--]]--

local lockfile = {}
local lockfile_mt = { __index = lockfile }

function lockfile.new(path)
    if not path then
        local DataStorage = require("datastorage")
        path = DataStorage:getSettingsDir() .. "/lazyko-lock.json"
    end
    local self = setmetatable({
        path = path,
        entries = {},
        last_written = nil,
    }, lockfile_mt)
    self:read()
    return self
end

function lockfile:read()
    local f = io.open(self.path, "r")
    if not f then
        self.entries = {}
        return self.entries, nil
    end

    local content = f:read("*a")
    f:close()

    if content == "" then
        self.entries = {}
        return self.entries, nil
    end

    local rapidjson = require("rapidjson")
    local ok, data = pcall(rapidjson.decode, content)
    if not ok or type(data) ~= "table" then
        return nil, "Failed to parse lockfile: " .. tostring(data)
    end

    self.entries = data
    return self.entries, nil
end

function lockfile:write()
    local rapidjson = require("rapidjson")
    local content = rapidjson.encode(self.entries, { pretty = true })

    local f, err = io.open(self.path, "w")
    if not f then
        return nil, "Cannot write lockfile: " .. tostring(err)
    end

    f:write(content)
    f:close()
    self.last_written = os.date("!%Y-%m-%dT%H:%M:%SZ")
    return true, nil
end

function lockfile:add(entry)
    self.entries[entry.repo] = {
        name = entry.name,
        repo = entry.repo,
        sha = entry.sha,
        ref = entry.ref,
        installed_at = entry.installed_at or os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }
    return self:write()
end

function lockfile:remove(repo)
    self.entries[repo] = nil
    return self:write()
end

function lockfile:get(repo)
    return self.entries[repo]
end

function lockfile:all()
    return self.entries
end

function lockfile:restore(inst, plugins_dir, progress_cb)
    local results = {}
    local errors = {}

    for repo, entry in pairs(self.entries) do
        if progress_cb then
            progress_cb(repo)
        end

        -- Build a minimal spec from the lock entry
        local spec = {
            repo = repo,
            commit = entry.sha,
        }

        local result, err = inst:install(spec, plugins_dir)
        if result then
            results[#results + 1] = result
        else
            errors[#errors + 1] = repo .. ": " .. tostring(err)
        end
    end

    return results, errors
end

return lockfile
