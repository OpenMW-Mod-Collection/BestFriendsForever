---@diagnostic disable: undefined-field, param-type-mismatch
---@omw-context player
local storage = require("openmw.storage")

local iconsUI = require("scripts.BestFriendsForever.ui.follower.icons")
local followerHUD = require("scripts.BestFriendsForever.ui.hud")
local followerMenu = require("scripts.BestFriendsForever.ui.menu")
local followerTooltip = require("scripts.BestFriendsForever.ui.tooltip")
local downedFollowers = require("scripts.BestFriendsForever.ui.api.downedFollowers")
local rawUI = require("scripts.BestFriendsForever.ui.api.rawUI")
local defaults = require("scripts.BestFriendsForever.ui.api.defaults")

local sectionWrapper = storage.playerSection("SettingsBestFriendsForever_HUDWrapper")

---@class FollowerIconSuffixSpec
---@field suffix string
---@field rule fun(actor: openmw.GObject): boolean|nil

---@param suffix string
---@return string
local function normalizeSuffix(suffix)
    if type(suffix) ~= "string" then
        error("registerFollowerIconSuffix: suffix must be a non-empty key", 3)
    end
    local key = suffix:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if key == "" or not key:match("^[%w_ ]+$") then
        error("registerFollowerIconSuffix: suffix must be a non-empty key", 3)
    end
    return key:lower()
end

---@param spec FollowerIconSuffixSpec
local function registerFollowerIconSuffix(spec)
    if type(spec) ~= "table" then
        error("registerFollowerIconSuffix: definition must be a table", 2)
    end
    local suffix = normalizeSuffix(spec.suffix)
    local rule = spec.rule
    if type(rule) ~= "function" then
        error("registerFollowerIconSuffix requires a rule function", 3)
    end
    iconsUI.addSuffixRule(suffix, rule)
end

---@class FollowerIconHighlight
---@field name string Unique registration name.
---@field predicate fun(followerState: table, followerData: table): boolean|nil

---@param definition FollowerIconHighlight
local function registerFollowerIconHighlight(definition)
    if type(definition) ~= "table" then
        error("registerFollowerIconHighlight: definition must be a table", 2)
    end
    if type(definition.name) ~= "string" or definition.name == "" then
        error("registerFollowerIconHighlight: name must be a non-empty string", 2)
    end
    if type(definition.predicate) ~= "function" then
        error("registerFollowerIconHighlight: predicate must be a function", 2)
    end

    iconsUI.addHighlight(definition.name, definition.predicate)
    followerHUD.rebuild()
end

local function registerFollowerTooltipField(definition)
    followerTooltip.registerField(definition)
    followerHUD.rebuildTooltip()
end

local function setPosSettings(x, y)
    sectionWrapper:set("position", { posX = x, posY = y })
end

local api = {
    version = 8,
    getDownedFollowers = downedFollowers.get,
    setPosSettings = setPosSettings,
    registerFollowerIconSuffix = registerFollowerIconSuffix,
    registerFollowerIconHighlight = registerFollowerIconHighlight,
    registerFollowerTooltipField = registerFollowerTooltipField,
    registerFollowerMenuButton = followerMenu.registerButton,
    getRawUI = rawUI.getRawUI,
    getFollowerWidget = rawUI.getFollowerWidget,
    refreshRawUI = rawUI.refreshRawUI,
    rebuildRawUI = rawUI.rebuildRawUI,
    registerRawUIMutator = rawUI.registerRawUIMutator,
}

-- Built-in registrations use the same public surface as external addons.
defaults.register(api)

return {
    interface = api,
}
