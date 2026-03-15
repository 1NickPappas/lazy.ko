--[[--
lazy.ko — A modern, lazy plugin manager for KOReader.
https://github.com/1NickPappas/lazy.ko

@module koplugin.lazyko
--]]--

local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

local LazyKo = WidgetContainer:extend{
    name        = "lazyko",
    is_doc_only = false,
}

function LazyKo:init()
    self.ui.menu:registerToMainMenu(self)

    local LuaSettings = require("luasettings")
    local DataStorage = require("datastorage")

    self.settings_path = DataStorage:getSettingsDir() .. "/lazyko.settings.lua"
    self.settings = LuaSettings:open(self.settings_path)

    if self.settings:nilOrTrue("first_run") then
        self.settings:saveSetting("first_run", true)
    end
    if self.settings:hasNot("github_token") then
        self.settings:saveSetting("github_token", nil)
    end
    if self.settings:nilOrTrue("install_missing") and not self.settings:has("install_missing") then
        self.settings:saveSetting("install_missing", true)
    end
    if self.settings:hasNot("ignored_plugins") then
        self.settings:saveSetting("ignored_plugins", {})
    end
    self.settings:flush()

    -- Parse user plugin specs
    local spec = require("spec")
    self.config_path = DataStorage:getSettingsDir() .. "/lazyko.lua"
    self.specs, self.spec_errors = spec.parse(self.config_path)

    -- Load lockfile
    local lf = require("lockfile")
    self.lockfile = lf.new()

    -- First-run: auto-scan for existing plugins
    if self.settings:isTrue("first_run") then
        local sc = require("scanner")
        local ignored = self.settings:readSetting("ignored_plugins") or {}
        local s = sc.new(self.lockfile, self.specs, ignored)
        self.discovered = s:scan(self:_getPluginsDir())
        self.settings:saveSetting("first_run", false)
        self.settings:flush()
    end
end

function LazyKo:addToMainMenu(menu_items)
    local version = require("version")

    menu_items.lazyko = {
        text_func = function()
            if self.update_count and self.update_count > 0 then
                return _("lazy.ko") .. " (" .. self.update_count .. " " .. _("updates") .. ")"
            end
            return _("lazy.ko")
        end,
        sorting_hint = "more_tools",
        sub_item_table = {
            {
                text = _("About lazy.ko"),
                callback = function()
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    local lock_info = ""
                    if self.lockfile.last_written then
                        lock_info = "\nLockfile updated: " .. self.lockfile.last_written
                    end
                    UIManager:show(InfoMessage:new{
                        text = _("lazy.ko v" .. version.string
                            .. " — " .. version.name
                            .. "\n\nA modern, lazy plugin manager for KOReader."
                            .. "\n\nSettings: " .. self.settings_path
                            .. "\nLockfile: " .. self.lockfile.path
                            .. lock_info),
                    })
                end,
            },
            {
                text_func = function()
                    return _("Plugins") .. " (" .. #self.specs .. ")"
                end,
                sub_item_table_func = function()
                    local items = {}
                    local statuses = self:_getStatuses()
                    for _, s in ipairs(self.specs) do
                        local info = statuses[s.repo]
                        local status_tag = ""
                        if info then
                            local st = info.status
                            if st == "installed" then status_tag = " [installed]"
                            elseif st == "update_available" then status_tag = " [update]"
                            elseif st == "missing" then status_tag = " [missing]"
                            elseif st == "pinned" then status_tag = " [pinned]"
                            elseif st == "orphaned" then status_tag = " [orphaned]"
                            end
                        end
                        items[#items + 1] = {
                            text = s.repo .. status_tag,
                            sub_item_table = {
                                {
                                    text = _("Info"),
                                    callback = function()
                                        local InfoMessage = require("ui/widget/infomessage")
                                        local UIManager = require("ui/uimanager")
                                        local details = s.repo
                                        if s.branch then details = details .. "\nBranch: " .. s.branch end
                                        if s.tag then details = details .. "\nTag: " .. s.tag end
                                        if s.commit then details = details .. "\nCommit: " .. s.commit end
                                        if s.pin then details = details .. "\nPinned" end
                                        if info and info.lock then
                                            details = details .. "\nSHA: " .. info.lock.sha:sub(1, 8)
                                        end
                                        UIManager:show(InfoMessage:new{ text = details })
                                    end,
                                },
                                {
                                    text = _("Install"),
                                    callback = function()
                                        self:_installPlugin(s)
                                    end,
                                },
                            },
                        }
                    end
                    if #items == 0 then
                        items[#items + 1] = {
                            text = _("No plugins configured"),
                            enabled = false,
                        }
                    end
                    return items
                end,
            },
            {
                text_func = function()
                    if #self.spec_errors > 0 then
                        return _("Spec errors") .. " (" .. #self.spec_errors .. ")"
                    end
                    return _("Spec errors")
                end,
                enabled_func = function()
                    return #self.spec_errors > 0
                end,
                callback = function()
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    UIManager:show(InfoMessage:new{
                        text = table.concat(self.spec_errors, "\n\n"),
                    })
                end,
            },
            {
                text_func = function()
                    local discovered = self.discovered or {}
                    if #discovered > 0 then
                        return _("Discovered") .. " (" .. #discovered .. ")"
                    end
                    return _("Scan for plugins")
                end,
                sub_item_table_func = function()
                    local items = {}
                    local discovered = self.discovered or {}
                    if #discovered == 0 then
                        items[#items + 1] = {
                            text = _("Scan now"),
                            callback = function()
                                local sc = require("scanner")
                                local ignored = self.settings:readSetting("ignored_plugins") or {}
                                local s = sc.new(self.lockfile, self.specs, ignored)
                                self.discovered = s:scan(self:_getPluginsDir())
                                local InfoMessage = require("ui/widget/infomessage")
                                local UIManager = require("ui/uimanager")
                                UIManager:show(InfoMessage:new{
                                    text = _("Found " .. #self.discovered .. " unmanaged plugin(s)."),
                                })
                            end,
                        }
                    end
                    for _, d in ipairs(discovered) do
                        local confidence = d.guess and d.guess.confidence or "none"
                        local guess_text = d.guess and d.guess.repo or "unknown"
                        items[#items + 1] = {
                            text = d.name .. " (" .. confidence .. ": " .. guess_text .. ")",
                            sub_item_table = {
                                {
                                    text = _("Info"),
                                    callback = function()
                                        local InfoMessage = require("ui/widget/infomessage")
                                        local UIManager = require("ui/uimanager")
                                        local details = "Name: " .. d.name .. "\nDir: " .. d.dir
                                        if d.meta then
                                            if d.meta.fullname then details = details .. "\nFull name: " .. tostring(d.meta.fullname) end
                                            if d.meta.description then details = details .. "\n" .. tostring(d.meta.description) end
                                        end
                                        if d.guess then
                                            details = details .. "\nGuessed repo: " .. d.guess.repo .. " (" .. d.guess.confidence .. ")"
                                        end
                                        UIManager:show(InfoMessage:new{ text = details })
                                    end,
                                },
                                {
                                    text = _("Adopt"),
                                    callback = function()
                                        local sc = require("scanner")
                                        local ignored = self.settings:readSetting("ignored_plugins") or {}
                                        local s = sc.new(self.lockfile, self.specs, ignored)
                                        if d.guess and d.guess.confidence == "low" then
                                            local InputDialog = require("ui/widget/inputdialog")
                                            local UIManager = require("ui/uimanager")
                                            local dialog
                                            dialog = InputDialog:new{
                                                title = _("Enter repo for " .. d.name),
                                                input = d.guess.repo,
                                                buttons = {
                                                    {
                                                        {
                                                            text = _("Cancel"),
                                                            id = "close",
                                                            callback = function()
                                                                UIManager:close(dialog)
                                                            end,
                                                        },
                                                        {
                                                            text = _("Adopt"),
                                                            is_enter_default = true,
                                                            callback = function()
                                                                d.guess.repo = dialog:getInputText()
                                                                s:adopt(d)
                                                                UIManager:close(dialog)
                                                                local InfoMessage = require("ui/widget/infomessage")
                                                                UIManager:show(InfoMessage:new{
                                                                    text = _("Adopted " .. d.name),
                                                                })
                                                            end,
                                                        },
                                                    },
                                                },
                                            }
                                            UIManager:show(dialog)
                                            dialog:onShowKeyboard()
                                        else
                                            s:adopt(d)
                                            local InfoMessage = require("ui/widget/infomessage")
                                            local UIManager = require("ui/uimanager")
                                            UIManager:show(InfoMessage:new{
                                                text = _("Adopted " .. d.name),
                                            })
                                        end
                                    end,
                                },
                                {
                                    text = _("Ignore"),
                                    callback = function()
                                        local sc = require("scanner")
                                        local ignored = self.settings:readSetting("ignored_plugins") or {}
                                        local s = sc.new(self.lockfile, self.specs, ignored)
                                        s:ignore(d.name, self.settings)
                                        -- Remove from discovered list
                                        for i, dd in ipairs(self.discovered) do
                                            if dd.name == d.name then
                                                table.remove(self.discovered, i)
                                                break
                                            end
                                        end
                                        local InfoMessage = require("ui/widget/infomessage")
                                        local UIManager = require("ui/uimanager")
                                        UIManager:show(InfoMessage:new{
                                            text = _("Ignored " .. d.name),
                                        })
                                    end,
                                },
                            },
                        }
                    end
                    return items
                end,
            },
            {
                text = _("Sync"),
                callback = function()
                    local ConfirmBox = require("ui/widget/confirmbox")
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    local NetworkMgr = require("ui/network/manager")

                    if not NetworkMgr:isConnected() then
                        NetworkMgr:runWhenOnline(function()
                            -- re-trigger via menu
                        end)
                        return
                    end

                    UIManager:show(ConfirmBox:new{
                        text = _("Run full sync? This will clean orphans, install missing, and update plugins."),
                        ok_text = _("Sync"),
                        ok_callback = function()
                            UIManager:scheduleIn(0.1, function()
                                local engine = self:_getSyncEngine()
                                local result = engine:run(self:_getPluginsDir())
                                local parts = {}
                                if #result.cleaned > 0 then
                                    parts[#parts + 1] = "Cleaned: " .. #result.cleaned
                                end
                                if #result.installed > 0 then
                                    parts[#parts + 1] = "Installed: " .. #result.installed
                                end
                                if #result.updated > 0 then
                                    parts[#parts + 1] = "Updated: " .. #result.updated
                                end
                                if #result.errors > 0 then
                                    parts[#parts + 1] = "\nErrors:\n" .. table.concat(result.errors, "\n")
                                end
                                local msg = #parts > 0 and table.concat(parts, "\n") or "Everything up to date."
                                UIManager:show(InfoMessage:new{ text = msg })
                            end)
                        end,
                    })
                end,
            },
            {
                text = _("Check for updates"),
                callback = function()
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    local NetworkMgr = require("ui/network/manager")

                    if not NetworkMgr:isConnected() then
                        UIManager:show(InfoMessage:new{
                            text = _("No network connection."),
                        })
                        return
                    end

                    UIManager:scheduleIn(0.1, function()
                        local statuses = self:_getStatuses()
                        local engine = self:_getSyncEngine()
                        local count = engine:check_updates(statuses)
                        self.update_count = count
                        if count > 0 then
                            UIManager:show(InfoMessage:new{
                                text = count .. _(" update(s) available."),
                            })
                        else
                            UIManager:show(InfoMessage:new{
                                text = _("All plugins up to date."),
                            })
                        end
                    end)
                end,
            },
            {
                text = _("Restore from lockfile"),
                callback = function()
                    local ConfirmBox = require("ui/widget/confirmbox")
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    local NetworkMgr = require("ui/network/manager")

                    local count = 0
                    for _ in pairs(self.lockfile:all()) do count = count + 1 end
                    if count == 0 then
                        UIManager:show(InfoMessage:new{
                            text = _("Lockfile is empty. Nothing to restore."),
                        })
                        return
                    end

                    if not NetworkMgr:isConnected() then
                        UIManager:show(InfoMessage:new{
                            text = _("No network connection."),
                        })
                        return
                    end

                    UIManager:show(ConfirmBox:new{
                        text = _("Restore " .. count .. " plugin(s) from lockfile?"),
                        ok_text = _("Restore"),
                        ok_callback = function()
                            UIManager:scheduleIn(0.1, function()
                                local inst = require("installer")
                                local client = self:_getGithubClient()
                                local pipeline = inst.new(client)
                                local results, errors = self.lockfile:restore(pipeline, self:_getPluginsDir())
                                local msg = _("Restored " .. #results .. " plugin(s).")
                                if #errors > 0 then
                                    msg = msg .. "\n\nErrors:\n" .. table.concat(errors, "\n")
                                end
                                UIManager:show(InfoMessage:new{ text = msg })
                            end)
                        end,
                    })
                end,
            },
            {
                text = _("Settings"),
                sub_item_table = {
                    {
                        text_func = function()
                            local token = self.settings:readSetting("github_token")
                            if token then
                                return _("GitHub token (set)")
                            end
                            return _("GitHub token (not set)")
                        end,
                        callback = function()
                            local InputDialog = require("ui/widget/inputdialog")
                            local UIManager = require("ui/uimanager")
                            local dialog
                            dialog = InputDialog:new{
                                title = _("GitHub Personal Access Token"),
                                input = self.settings:readSetting("github_token") or "",
                                input_hint = "ghp_...",
                                buttons = {
                                    {
                                        {
                                            text = _("Cancel"),
                                            id = "close",
                                            callback = function()
                                                UIManager:close(dialog)
                                            end,
                                        },
                                        {
                                            text = _("Clear"),
                                            callback = function()
                                                self.settings:saveSetting("github_token", nil)
                                                self.settings:flush()
                                                UIManager:close(dialog)
                                            end,
                                        },
                                        {
                                            text = _("Save"),
                                            is_enter_default = true,
                                            callback = function()
                                                local token = dialog:getInputText()
                                                if token and token ~= "" then
                                                    self.settings:saveSetting("github_token", token)
                                                else
                                                    self.settings:saveSetting("github_token", nil)
                                                end
                                                self.settings:flush()
                                                UIManager:close(dialog)
                                            end,
                                        },
                                    },
                                },
                            }
                            UIManager:show(dialog)
                            dialog:onShowKeyboard()
                        end,
                    },
                    {
                        text = _("Check connection"),
                        callback = function()
                            local InfoMessage = require("ui/widget/infomessage")
                            local UIManager = require("ui/uimanager")
                            local NetworkMgr = require("ui/network/manager")
                            if not NetworkMgr:isConnected() then
                                UIManager:show(InfoMessage:new{
                                    text = _("No network connection."),
                                })
                                return
                            end
                            local gh = require("github")
                            local client = gh.new{ token = self.settings:readSetting("github_token") }
                            local data, err = client:_api("rate_limit")
                            if not data then
                                UIManager:show(InfoMessage:new{
                                    text = _("Connection failed: ") .. tostring(err),
                                })
                                return
                            end
                            local rl = client:check_rate_limit()
                            UIManager:show(InfoMessage:new{
                                text = _("Connected to GitHub!"
                                    .. "\n\nRate limit: " .. tostring(rl.remaining)
                                    .. "/" .. tostring(rl.limit)
                                    .. "\nResets at: " .. os.date("%H:%M", rl.reset)),
                            })
                        end,
                    },
                },
            },
        },
    }
end

function LazyKo:_getPluginsDir()
    local DataStorage = require("datastorage")
    return DataStorage:getDataDir() .. "/plugins"
end

function LazyKo:_getGithubClient()
    local gh = require("github")
    return gh.new{ token = self.settings:readSetting("github_token") }
end

function LazyKo:_getSyncEngine()
    local s = require("sync")
    local inst = require("installer")
    local client = self:_getGithubClient()
    local pipeline = inst.new(client)
    return s.new(self.specs, self.lockfile, pipeline, client)
end

function LazyKo:_getStatuses()
    local s = require("sync")
    local inst = require("installer")
    local client = self:_getGithubClient()
    local pipeline = inst.new(client)
    local engine = s.new(self.specs, self.lockfile, pipeline, client)
    return engine:compute_status(self:_getPluginsDir())
end

function LazyKo:_installPlugin(spec)
    local ConfirmBox = require("ui/widget/confirmbox")
    local InfoMessage = require("ui/widget/infomessage")
    local UIManager = require("ui/uimanager")
    local NetworkMgr = require("ui/network/manager")

    if not NetworkMgr:isConnected() then
        NetworkMgr:runWhenOnline(function()
            self:_installPlugin(spec)
        end)
        return
    end

    UIManager:show(ConfirmBox:new{
        text = _("Install " .. spec.repo .. "?"),
        ok_text = _("Install"),
        ok_callback = function()
            local inst = require("installer")
            local client = self:_getGithubClient()
            local pipeline = inst.new(client)

            UIManager:show(InfoMessage:new{
                text = _("Installing " .. spec.repo .. "..."),
                timeout = 1,
            })

            UIManager:scheduleIn(0.1, function()
                local result, err = pipeline:install(spec, self:_getPluginsDir())
                if not result then
                    UIManager:show(InfoMessage:new{
                        text = _("Install failed: ") .. tostring(err),
                    })
                    return
                end
                self.lockfile:add(result)
                UIManager:show(InfoMessage:new{
                    text = _("Installed " .. result.name .. "\nSHA: " .. result.sha:sub(1, 8)),
                })
            end)
        end,
    })
end

return LazyKo
