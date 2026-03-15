--[[--
Sync engine — reconcile specs, lockfile, and filesystem.

@module koplugin.sync
--]]--

local sync = {}
local sync_mt = { __index = sync }

function sync.new(specs, lock, inst, gh)
    return setmetatable({
        specs = specs,
        lockfile = lock,
        installer = inst,
        github = gh,
    }, sync_mt)
end

function sync:compute_status(plugins_dir)
    local lfs = require("libs/libkoreader-lfs")
    local statuses = {}
    local lock_entries = self.lockfile:all()

    -- Index specs by repo
    local spec_by_repo = {}
    for _, s in ipairs(self.specs) do
        spec_by_repo[s.repo] = s
    end

    -- Check each spec
    for _, s in ipairs(self.specs) do
        local lock_entry = lock_entries[s.repo]
        local dir_name = lock_entry and lock_entry.name or nil
        local dir_exists = false
        if dir_name then
            local attr = lfs.attributes(plugins_dir .. "/" .. dir_name .. ".koplugin")
            dir_exists = attr ~= nil
        end

        if s.pin and lock_entry and dir_exists then
            statuses[s.repo] = { status = "pinned", spec = s, lock = lock_entry }
        elseif lock_entry and dir_exists then
            statuses[s.repo] = { status = "installed", spec = s, lock = lock_entry }
        else
            statuses[s.repo] = { status = "missing", spec = s, lock = lock_entry }
        end
    end

    -- Check for orphans (in lockfile but not in specs)
    for repo, entry in pairs(lock_entries) do
        if not spec_by_repo[repo] then
            statuses[repo] = { status = "orphaned", lock = entry }
        end
    end

    return statuses
end

function sync:check_updates(statuses)
    local update_count = 0
    for repo, info in pairs(statuses) do
        if info.status == "installed" and info.lock then
            local owner, name = repo:match("^([^/]+)/(.+)$")
            if owner and name then
                local ref = info.lock.ref or "HEAD"
                local sha, err = self.github:get_head_sha(owner, name, ref)
                if sha and sha ~= info.lock.sha then
                    info.status = "update_available"
                    info.remote_sha = sha
                    update_count = update_count + 1
                end
            end
        end
    end
    return update_count
end

function sync:clean(statuses, plugins_dir)
    local cleaned = {}
    for repo, info in pairs(statuses) do
        if info.status == "orphaned" and info.lock then
            local dir = plugins_dir .. "/" .. info.lock.name .. ".koplugin"
            self.installer:_rmdir(dir)
            self.lockfile:remove(repo)
            cleaned[#cleaned + 1] = repo
        end
    end
    return cleaned
end

function sync:install_missing(statuses, plugins_dir)
    local installed = {}
    local errors = {}
    for repo, info in pairs(statuses) do
        if info.status == "missing" and info.spec then
            local result, err = self.installer:install(info.spec, plugins_dir)
            if result then
                self.lockfile:add(result)
                installed[#installed + 1] = result
            else
                errors[#errors + 1] = repo .. ": " .. tostring(err)
            end
        end
    end
    return installed, errors
end

function sync:update(statuses, plugins_dir)
    local updated = {}
    local errors = {}
    for repo, info in pairs(statuses) do
        if info.status == "update_available" and info.spec then
            -- Remove old installation
            if info.lock and info.lock.name then
                local dir = plugins_dir .. "/" .. info.lock.name .. ".koplugin"
                self.installer:_rmdir(dir)
            end
            -- Install new version
            local result, err = self.installer:install(info.spec, plugins_dir)
            if result then
                self.lockfile:add(result)
                updated[#updated + 1] = result
            else
                errors[#errors + 1] = repo .. ": " .. tostring(err)
            end
        end
    end
    return updated, errors
end

function sync:run(plugins_dir)
    local statuses = self:compute_status(plugins_dir)

    -- Clean orphans
    local cleaned = self:clean(statuses, plugins_dir)

    -- Install missing
    local installed, install_errors = self:install_missing(statuses, plugins_dir)

    -- Check and apply updates
    self:check_updates(statuses)
    local updated, update_errors = self:update(statuses, plugins_dir)

    -- Merge errors
    local all_errors = {}
    for _, e in ipairs(install_errors) do all_errors[#all_errors + 1] = e end
    for _, e in ipairs(update_errors) do all_errors[#all_errors + 1] = e end

    return {
        cleaned = cleaned,
        installed = installed,
        updated = updated,
        errors = all_errors,
    }
end

return sync
