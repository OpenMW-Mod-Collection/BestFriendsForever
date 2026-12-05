---@omw-context player|global
-- Declarative enable/disable map for the settings page.
--
-- Applied by `settings/conditional.lua`; that file owns the mechanics. Rules
-- live here so the whole dependency graph can be read in one place instead of
-- being scattered across nine group files.
--
-- Shape:
--   [sourceGroupKey] = {
--     {
--       source = "settingKey",         -- setting whose value drives the rule
--       target = "settingKey",         -- one target in the same group
--       when = function(value, get) end,
--     },
--     {
--       source = "settingKey",
--       targetGroup = "otherGroupKey", -- every setting in another group
--       targetKeys = { "a", "b" },     -- optional subset of that group
--       when = function(value, get) end,
--     },
--   }
--
-- `when` receives a plain copy of the source value and a `get(key)` accessor
-- for the rest of the source group's values (for rules that need two settings).
-- It returns:
--   false/nil -> target stays enabled
--   true      -> whole control greyed out and non-interactive
--   table     -> per-key disabled map, e.g. { healthWidth = true }
--
-- Values are never rewritten; a disabled target keeps whatever the user set.

local M = {}

-- Storage values that are tables arrive either as plain tables (when the
-- controller copies them with `getCopy`) or as read-only userdata proxies
-- (`type(v) == "userdata"`), so accept both everywhere.
local function isTable(value)
    local kind = type(value)
    return kind == "table" or kind == "userdata"
end

local function isOff(value)
    return value == false
end

local function elementOff(elements, key)
    return not isTable(elements) or elements[key] ~= true
end

-- Mirrors the `~= false` checks used by the HUD and tooltip, so an element that
-- is missing from an old save still counts as enabled.
local function elementFalse(elements, key)
    return isTable(elements) and elements[key] == false
end

local function anyBar(elements)
    return isTable(elements)
        and (elements.health == true or elements.magicka == true or elements.fatigue == true)
end

local function anyLabelVisible(elements, labels)
    if not isTable(elements) or not isTable(labels) then
        return false
    end
    return (elements.health == true and labels.health == true)
        or (elements.magicka == true and labels.magicka == true)
        or (elements.fatigue == true and labels.fatigue == true)
end

local function barDimensionsDisabled(elements)
    if not isTable(elements) then
        return true
    end
    local health = elements.health == true
    local magicka = elements.magicka == true
    local fatigue = elements.fatigue == true
    if not (health or magicka or fatigue) then
        return true
    end
    return {
        healthWidth = not health,
        healthHeight = not health,
        magickaWidth = not magicka,
        magickaHeight = not magicka,
        fatigueWidth = not fatigue,
        fatigueHeight = not fatigue,
    }
end

local function barLabelsDisabled(elements)
    if not isTable(elements) then
        return true
    end
    local health = elements.health == true
    local magicka = elements.magicka == true
    local fatigue = elements.fatigue == true
    if not (health or magicka or fatigue) then
        return true
    end
    return {
        health = not health,
        magicka = not magicka,
        fatigue = not fatigue,
    }
end

M.player = {
    SettingsBestFriendsForever_HUDWrapper = {
        { source = "enable", targetGroup = "SettingsBestFriendsForever_HUDFollower", when = isOff },
        { source = "enable", target = "pollingRate", when = isOff },
        { source = "enable", target = "position", when = isOff },
        { source = "enable", target = "dragModifier", when = isOff },
        { source = "enable", target = "expansionDirectionV", when = isOff },
        { source = "enable", target = "expansionDirectionH", when = isOff },
        { source = "enable", target = "hudOrientation", when = isOff },
        { source = "enable", target = "widgetInterval", when = isOff },
        { source = "enable", target = "maxWidgets", when = isOff },
        { source = "enable", target = "hudFollowerScope", when = isOff },
        { source = "enable", target = "primarySort", when = isOff },
        { source = "enable", target = "keepSummonsAtBottom", when = isOff },
        { source = "enable", target = "enableBordersAndBg", when = isOff },
        { source = "enable", target = "hudDisplay", when = isOff },
    },

    SettingsBestFriendsForever_HUDFollower = {
        -- Name
        { source = "enabledElements", target = "nameTextSize", when = function(v) return elementOff(v, "name") end },
        { source = "enabledElements", target = "nameColor", when = function(v) return elementOff(v, "name") end },

        -- Subheader
        {
            source = "enabledElements",
            target = "subheaderDisplayMode",
            when = function(v) return elementFalse(v, "subheader") end,
        },
        {
            source = "enabledElements",
            target = "subheaderTextSize",
            when = function(v) return elementFalse(v, "subheader") end,
        },
        {
            source = "enabledElements",
            target = "subheaderColor",
            when = function(v) return elementFalse(v, "subheader") end,
        },

        -- Bars
        { source = "enabledElements", target = "barDimensions", when = barDimensionsDisabled },
        { source = "enabledElements", target = "barLabels", when = barLabelsDisabled },
        { source = "enabledElements", target = "barInterval", when = function(v) return not anyBar(v) end },
        { source = "enabledElements", target = "barAlignment", when = function(v) return not anyBar(v) end },
        {
            source = "enabledElements",
            target = "labelDisplayMode",
            when = function(v, get) return not anyLabelVisible(v, get("barLabels")) end,
        },
        {
            source = "enabledElements",
            target = "barLabelColor",
            when = function(v, get) return not anyLabelVisible(v, get("barLabels")) end,
        },
        { source = "enabledElements", target = "healthBarColor", when = function(v) return elementOff(v, "health") end },
        { source = "enabledElements", target = "magickaBarColor", when = function(v) return elementOff(v, "magicka") end },
        { source = "enabledElements", target = "fatigueBarColor", when = function(v) return elementOff(v, "fatigue") end },

        -- Icons
        { source = "enabledElements", target = "iconPreset", when = function(v) return elementFalse(v, "icons") end },
        { source = "enabledElements", target = "iconDisplayMode", when = function(v) return elementFalse(v, "icons") end },
        { source = "enabledElements", target = "iconSize", when = function(v) return elementFalse(v, "icons") end },
        { source = "enabledElements", target = "iconOrientation", when = function(v) return elementFalse(v, "icons") end },
        { source = "enabledElements", target = "iconSide", when = function(v) return elementFalse(v, "icons") end },
        { source = "enabledElements", target = "iconInterval", when = function(v) return elementFalse(v, "icons") end },
        {
            source = "enabledElements",
            target = "iconBackgroundColor",
            when = function(v) return elementFalse(v, "icons") end,
        },
    },

    SettingsBestFriendsForever_tooltip = {
        {
            source = "enabledFields",
            target = "diseaseVerbosity",
            when = function(v) return elementFalse(v, "diseases") end,
        },
    },
}

M.global = {
    SettingsBestFriendsForever_toggles = {
        {
            source = "enableImmortality",
            targetGroup = "SettingsBestFriendsForever_immortality",
            when = isOff,
        },
        {
            source = "enableImmortality",
            targetGroup = "SettingsBestFriendsForever_blacklist",
            targetKeys = { "immortalityBlacklistMWScript", "immortalityScriptBlacklist" },
            when = isOff,
        },
        {
            source = "enableCatchUp",
            targetGroup = "SettingsBestFriendsForever_catchUp",
            when = isOff,
        },
        {
            source = "enableWard",
            targetGroup = "SettingsBestFriendsForever_ward",
            when = isOff,
        },
        {
            source = "enableTeleport",
            targetGroup = "SettingsBestFriendsForever_blacklist",
            targetKeys = { "teleportBlacklistMWScript", "teleportScriptBlacklist" },
            when = isOff,
        },
    },

    SettingsBestFriendsForever_ward = {
        {
            source = "protections",
            target = "statDamageCheckFrequency",
            when = function(v)
                return not isTable(v) or v.statDamage ~= true
            end,
        },
    },
}

return M
