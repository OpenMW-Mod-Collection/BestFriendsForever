---@omw-context player

local menuItems = require("scripts.BestFriendsForever.ui.api.defaults.menuItems")
local iconSuffixes = require("scripts.BestFriendsForever.ui.api.defaults.iconSuffixes")
local tooltipFields = require("scripts.BestFriendsForever.ui.api.defaults.tooltipFields")

local defaults = {}

---@param api table
function defaults.register(api)
    for _, button in ipairs(menuItems) do
        api.registerFollowerMenuButton(button)
    end
    for _, spec in ipairs(iconSuffixes) do
        api.registerFollowerIconSuffix(spec)
    end
    for _, field in ipairs(tooltipFields) do
        api.registerFollowerTooltipField(field)
    end
end

return defaults
