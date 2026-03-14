--[[--
lazy.ko — A modern, lazy plugin manager for KOReader.
https://github.com/1NickPappas/lazy.ko

@module koplugin.lazyko
--]]--

local WidgetContainer = require("ui/widget/container/widgetcontainer")
local InfoMessage     = require("ui/widget/infomessage")
local UIManager       = require("ui/uimanager")
local _               = require("gettext")

local VERSION = "0.1.0"

local LazyKo = WidgetContainer:extend{
    name        = "lazyko",
    is_doc_only = false,
}

function LazyKo:init()
    self.ui.menu:registerToMainMenu(self)
end

function LazyKo:addToMainMenu(menu_items)
    menu_items.lazyko = {
        text         = _("lazy.ko"),
        sorting_hint = "more_tools",
        sub_item_table = {
            {
                text = _("About lazy.ko"),
                callback = function()
                    UIManager:show(InfoMessage:new{
                        text = _("lazy.ko v" .. VERSION .. "\n\nA modern, lazy plugin manager for KOReader.")
                    })
                end,
            },
        },
    }
end

return LazyKo
