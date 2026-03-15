--[[--
Install pipeline — download, extract, validate, and rename plugins.

@module koplugin.installer
--]]--

local installer = {}
local installer_mt = { __index = installer }

function installer.new(github_client)
    local DataStorage = require("datastorage")
    return setmetatable({
        github = github_client,
        cache_dir = DataStorage:getDataDir() .. "/cache/lazyko",
    }, installer_mt)
end

function installer:install(spec, plugins_dir, callbacks)
    callbacks = callbacks or {}

    local owner, repo = spec.repo:match("^([^/]+)/(.+)$")
    if not owner or not repo then
        return nil, "Invalid repo format: " .. spec.repo
    end

    -- Resolve ref to concrete SHA
    local sha, ref, err = self:_resolve_ref(spec, owner, repo)
    if not sha then
        return nil, err
    end

    -- Download ZIP
    local zip_path
    zip_path, err = self:_download_zip(owner, repo, sha, callbacks.progress)
    if not zip_path then
        return nil, err
    end

    -- Extract ZIP
    local extracted_dir
    extracted_dir, err = self:_extract_zip(zip_path, owner, repo, sha)
    if not extracted_dir then
        self:_cleanup({ zip_path })
        return nil, err
    end

    -- Validate plugin
    local meta
    meta, err = self:_validate_plugin(extracted_dir)
    if not meta then
        self:_cleanup({ zip_path, extracted_dir })
        return nil, err
    end

    -- Rename to final .koplugin location
    local plugin_name = meta.name or repo
    local final_dir
    final_dir, err = self:_rename_to_koplugin(extracted_dir, plugin_name, plugins_dir)
    if not final_dir then
        self:_cleanup({ zip_path, extracted_dir })
        return nil, err
    end

    self:_cleanup({ zip_path })

    return {
        name = plugin_name,
        repo = spec.repo,
        sha = sha,
        ref = ref,
        dir = final_dir,
        installed_at = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }, nil
end

function installer:_resolve_ref(spec, owner, repo)
    if spec.commit then
        return spec.commit, spec.commit, nil
    end

    local ref = spec.tag or spec.branch
    if not ref then
        -- Resolve default branch HEAD
        local repo_data, err = self.github:get_repo(owner, repo)
        if not repo_data then
            return nil, nil, "Cannot fetch repo info: " .. tostring(err)
        end
        ref = repo_data.default_branch or "main"
    end

    local sha, err = self.github:get_head_sha(owner, repo, ref)
    if not sha then
        return nil, nil, "Cannot resolve ref '" .. ref .. "': " .. tostring(err)
    end

    return sha, ref, nil
end

function installer:_download_zip(owner, repo, ref, progress_cb)
    local lfs = require("libs/libkoreader-lfs")

    -- Ensure cache dir exists
    lfs.mkdir(self.cache_dir)

    local url = self.github:get_archive_url(owner, repo, ref)
    local dest = self.cache_dir .. "/" .. owner .. "-" .. repo .. "-" .. ref .. ".zip"

    local path, err = self.github:download(url, dest, progress_cb)
    if not path then
        return nil, "Download failed: " .. tostring(err)
    end
    return path, nil
end

function installer:_extract_zip(zip_path, owner, repo, sha)
    local ffi_archiver = require("ffi/archiver")
    local lfs = require("libs/libkoreader-lfs")

    local extract_dir = self.cache_dir .. "/" .. owner .. "-" .. repo .. "-extract"
    lfs.mkdir(extract_dir)

    local ok, err = pcall(function()
        local archive = ffi_archiver.Reader:open(zip_path)
        archive:extractToPath(extract_dir)
        archive:close()
    end)
    if not ok then
        return nil, "Extraction failed: " .. tostring(err)
    end

    -- GitHub ZIPs have a top-level dir like {repo}-{sha}/
    -- Find the actual extracted directory
    local top_dir
    for entry in lfs.dir(extract_dir) do
        if entry ~= "." and entry ~= ".." then
            local attr = lfs.attributes(extract_dir .. "/" .. entry)
            if attr and attr.mode == "directory" then
                top_dir = extract_dir .. "/" .. entry
                break
            end
        end
    end

    if not top_dir then
        return nil, "No directory found in extracted archive"
    end

    return top_dir, nil
end

function installer:_validate_plugin(extracted_dir)
    local meta_path = extracted_dir .. "/_meta.lua"
    local attr = lfs.attributes(meta_path)
    if not attr then
        return nil, "Not a valid KOReader plugin: _meta.lua not found"
    end

    local ok, meta = pcall(dofile, meta_path)
    if not ok or type(meta) ~= "table" then
        return nil, "Invalid _meta.lua in plugin"
    end

    return meta, nil
end

function installer:_rename_to_koplugin(extracted_dir, name, plugins_dir)
    local final_path = plugins_dir .. "/" .. name .. ".koplugin"

    -- Check if destination already exists
    local lfs = require("libs/libkoreader-lfs")
    local attr = lfs.attributes(final_path)
    if attr then
        -- Remove existing installation
        self:_rmdir(final_path)
    end

    local ok, err = os.rename(extracted_dir, final_path)
    if not ok then
        return nil, "Failed to move plugin to " .. final_path .. ": " .. tostring(err)
    end

    return final_path, nil
end

function installer:_cleanup(paths)
    for _, path in ipairs(paths) do
        os.remove(path)
        -- Also try removing as directory
        pcall(function()
            self:_rmdir(path)
        end)
    end
end

function installer:_rmdir(path)
    local lfs = require("libs/libkoreader-lfs")
    for entry in lfs.dir(path) do
        if entry ~= "." and entry ~= ".." then
            local full = path .. "/" .. entry
            local attr = lfs.attributes(full)
            if attr and attr.mode == "directory" then
                self:_rmdir(full)
            else
                os.remove(full)
            end
        end
    end
    lfs.rmdir(path)
end

return installer
