--[[--
Scanner — discover and adopt unmanaged .koplugin directories.

@module koplugin.scanner
--]]--

local scanner = {}
local scanner_mt = { __index = scanner }

function scanner.new(lock, specs, ignored_list)
    -- Index specs and lockfile by plugin name for quick lookup
    local managed = {}
    for repo, entry in pairs(lock:all()) do
        if entry.name then
            managed[entry.name] = true
        end
    end

    local specced = {}
    for _, s in ipairs(specs) do
        specced[s.repo] = true
    end

    local ignored = {}
    for _, name in ipairs(ignored_list or {}) do
        ignored[name] = true
    end

    return setmetatable({
        lockfile = lock,
        specs = specs,
        managed = managed,
        specced = specced,
        ignored = ignored,
    }, scanner_mt)
end

function scanner:scan(plugins_dir)
    local lfs = require("libs/libkoreader-lfs")
    local discovered = {}

    for entry in lfs.dir(plugins_dir) do
        if entry:match("%.koplugin$") and entry ~= "lazyko.koplugin" then
            local name = entry:gsub("%.koplugin$", "")
            if not self.managed[name] and not self.ignored[name] then
                local meta = self:_read_meta(plugins_dir .. "/" .. entry)
                local guess = self:_guess_repo(name, meta)
                discovered[#discovered + 1] = {
                    name = name,
                    dir = plugins_dir .. "/" .. entry,
                    meta = meta,
                    guess = guess,
                }
            end
        end
    end

    return discovered
end

function scanner:_read_meta(plugin_dir)
    local meta_path = plugin_dir .. "/_meta.lua"
    local ok, meta = pcall(dofile, meta_path)
    if ok and type(meta) == "table" then
        return meta
    end
    return nil
end

function scanner:_guess_repo(dir_name, meta)
    -- Try to extract repo from meta.homepage if it looks like a GitHub URL
    if meta and meta.homepage then
        local owner, repo = meta.homepage:match("github%.com/([%w%.%-_]+)/([%w%.%-_]+)")
        if owner and repo then
            return { repo = owner .. "/" .. repo, confidence = "high" }
        end
    end

    -- Try koreader/{name} as a common convention
    return { repo = "koreader/" .. dir_name, confidence = "low" }
end

function scanner:adopt(entry)
    self.lockfile:add({
        name = entry.name,
        repo = entry.guess and entry.guess.repo or ("unknown/" .. entry.name),
        sha = "unknown",
        ref = "unknown",
        installed_at = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    })
    self.managed[entry.name] = true
end

function scanner:ignore(dir_name, settings)
    self.ignored[dir_name] = true
    local list = settings:readSetting("ignored_plugins") or {}
    list[#list + 1] = dir_name
    settings:saveSetting("ignored_plugins", list)
    settings:flush()
end

return scanner
