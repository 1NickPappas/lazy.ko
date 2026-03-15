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
                text = _("Settings"),
                sub_item_table = {},
            },
        },
    }
end

return LazyKo
