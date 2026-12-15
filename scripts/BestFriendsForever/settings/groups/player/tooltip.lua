---@omw-context menu
local I = require("openmw.interfaces")

I.Settings.registerGroup {
    key = "SettingsBestFriendsForever_tooltip",
    page = "BestFriendsForever_HUD",
    l10n = "BestFriendsForever_settings",
    name = "tooltip_groupName",
    description = "tooltip_groupDesc",
    permanentStorage = true,
    order = 23,
    settings = {
        {
            key = "tooltipPosition",
            name = "tooltipPosition_name",
            description = "tooltipPosition_desc",
            renderer = "SuperSelect3",
            default = "Bottom Right",
            argument = {
                l10n = "BestFriendsForever_settings",
                items = {
                    "Top Left",
                    "Top Right",
                    "Bottom Left",
                    "Bottom Right",
                },
            },
        },
        {
            key = "enabledFields",
            name = "enabledFields_name",
            renderer = "multiCheckbox_V1",
            default = {
                class = true,
                summon = true,
                diseases = true,
                statDamage = true,
            },
            argument = {
                l10n = "BestFriendsForever_settings",
                keys = {
                    "class",
                    "summon",
                    "diseases",
                    "statDamage",
                },
            },
        },
        {
            key = "diseaseVerbosity",
            name = "diseaseVerbosity_name",
            renderer = "SuperSelect3",
            default = "Names",
            argument = {
                l10n = "BestFriendsForever_settings",
                items = {
                    "Names",
                    "By Type",
                    "Unclear",
                },
            },
        },
        {
            key = "lineBreaks",
            name = "lineBreaks_name",
            description = "lineBreaks_desc",
            renderer = "multiInput_V1",
            default = {
                diseases = 4,
                statDamage = 4,
            },
            argument = {
                mode = "number",
                keys = {
                    "diseases",
                    "statDamage",
                },
                l10n = "BestFriendsForever_settings",
                width = 60,
                integer = true,
                min = {
                    diseases = 1,
                    statDamage = 1,
                },
                max = {
                    diseases = 20,
                    statDamage = 20,
                },
            },
        },
    },
}
