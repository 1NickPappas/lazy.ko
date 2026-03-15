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
end

function LazyKo:addToMainMenu(menu_items)
    local version = require("version")

    menu_items.lazyko = {
        text = _("lazy.ko"),
        sorting_hint = "more_tools",
        sub_item_table = {
            {
                text = _("About lazy.ko"),
                callback = function()
                    local InfoMessage = require("ui/widget/infomessage")
                    local UIManager = require("ui/uimanager")
                    UIManager:show(InfoMessage:new{
                        text = _("lazy.ko v" .. version.string
                            .. " — " .. version.name
                            .. "\n\nA modern, lazy plugin manager for KOReader."
                            .. "\n\nSettings: " .. self.settings_path),
                    })
                end,
            },
            {
                text_func = function()
                    return _("Plugins") .. " (" .. #self.specs .. ")"
                end,
                sub_item_table_func = function()
                    local items = {}
                    for _, s in ipairs(self.specs) do
                        items[#items + 1] = {
                            text = s.repo,
                            callback = function()
                                local InfoMessage = require("ui/widget/infomessage")
                                local UIManager = require("ui/uimanager")
                                local details = s.repo
                                if s.branch then details = details .. "\nBranch: " .. s.branch end
                                if s.tag then details = details .. "\nTag: " .. s.tag end
                                if s.commit then details = details .. "\nCommit: " .. s.commit end
                                if s.pin then details = details .. "\nPinned" end
                                UIManager:show(InfoMessage:new{ text = details })
                            end,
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
                text = _("Settings"),
                sub_item_table = {},
            },
        },
    }
end

return LazyKo
