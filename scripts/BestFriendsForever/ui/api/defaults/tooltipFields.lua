---@diagnostic disable: param-type-mismatch, need-check-nil, undefined-field
---@omw-context player
local util = require("openmw.util")
local v2 = util.vector2
local ui = require("openmw.ui")
local I = require("openmw.interfaces")
local core = require("openmw.core")
local types = require("openmw.types")
local async = require("openmw.async")
local storage = require("openmw.storage")

local settingsCache = require("scripts.BestFriendsForever.utils.settingsCache")
local commonUI = require("scripts.BestFriendsForever.utils.commonUI")

local l10n = core.l10n("BestFriendsForever_ui")
local damagedColor = util.color.commaString(core.getGMST("fontcolor_color_negative"))
local settings = settingsCache.new(storage.playerSection("SettingsBestFriendsForever_tooltip"), async)

local function damagedLinesLayout(lines)
    local content = ui.content {}
    for i = 1, #lines do
        content:add {
            template = I.MWUI.templates.textNormal,
            props = {
                text = lines[i],
                textSize = 16,
                textShadow = true,
                textAlignH = ui.ALIGNMENT.Center,
                autoSize = true,
                size = v2(0, 0),
                textColor = damagedColor,
            },
        }
    end
    return {
        type = ui.TYPE.Flex,
        props = {
            horizontal = false,
            arrange = ui.ALIGNMENT.Center,
            autoSize = true,
        },
        content = content,
    }
end

local function getActorName(followerState)
    local actor = followerState.actor
    return actor.type.records[actor.recordId].name
end

local function getActorRole(followerState)
    local actor = followerState.actor
    if types.NPC.objectIsInstance(actor) then
        local npcRecord = types.NPC.records[actor.recordId]
        local classRecord = types.NPC.classes.records[npcRecord.class]
        local raceRecord = types.NPC.races.records[npcRecord.race]
        local role = {}
        if classRecord and classRecord.name then
            role[#role + 1] = classRecord.name
        end
        if raceRecord and raceRecord.name then
            role[#role + 1] = raceRecord.name
        end
        return table.concat(role, ", ")
    elseif types.Creature.objectIsInstance(actor) then
        local creatureRecord = types.Creature.records[actor.recordId]
        local role = commonUI.creatureTypeLabels[creatureRecord.type]
            or creatureRecord.type
            or creatureRecord.name
            or ""
        local baseCreatureId = creatureRecord.baseCreature
        if baseCreatureId ~= creatureRecord.id then
            local baseCreature = types.Creature.records[baseCreatureId]
            if baseCreature then
                return baseCreature.name .. ", " .. role
            end
        end
        return role
    end
end

local function wrapLines(items, every)
    every = math.max(1, math.floor(tonumber(every) or 4))
    local lines = {}
    for i = 1, #items, every do
        local chunk = {}
        local last = math.min(i + every - 1, #items)
        for j = i, last do
            chunk[#chunk + 1] = items[j]
        end
        local line = table.concat(chunk, ", ")
        if last < #items then
            line = line .. ","
        end
        lines[#lines + 1] = line
    end
    return lines
end

local function getDiseases(fData)
    local names = {}
    local diseaseTypes = {}
    local seenTypes = {}
    for _, spell in pairs(fData.spells) do
        if spell.type == core.magic.SPELL_TYPE.Blight or spell.type == core.magic.SPELL_TYPE.Disease then
            names[#names + 1] = core.magic.spells.records[spell.id].name
            local typeName = spell.type == core.magic.SPELL_TYPE.Blight and "Blight" or "Common"
            if not seenTypes[typeName] then
                seenTypes[typeName] = true
                diseaseTypes[#diseaseTypes + 1] = typeName
            end
        end
    end

    table.sort(names)
    table.sort(diseaseTypes)
    return names, diseaseTypes
end

local function getDiseaseLines(fData, verbosity)
    local names, diseaseTypes = getDiseases(fData)
    if #names == 0 then
        return nil
    end
    local lineBreaks = settings.lineBreaks or {}
    local every = lineBreaks.diseases or 4
    if verbosity == "By Type" then
        for i, typeName in ipairs(diseaseTypes) do
            diseaseTypes[i] = l10n(typeName)
        end
        local lines = wrapLines(diseaseTypes, every)
        lines[1] = l10n("followerTooltip_diseases", { diseases = lines[1] })
        return lines
    elseif verbosity == "Unclear" then
        return { l10n("followerTooltip_diseased") }
    end
    local lines = wrapLines(names, every)
    lines[1] = l10n("followerTooltip_diseases", { diseases = lines[1] })
    return lines
end

local function addStatName(names, recordList, statId)
    names[#names + 1] = recordList[statId].name
end

local function fillAffectedStats(stats, affectedStats, activeEffects, effectId)
    for statId, stat in pairs(stats) do
        local drain = activeEffects:getEffect(effectId, statId)
        if stat.damage - drain.magnitude > 0 then
            affectedStats[statId] = true
        end
    end
end

local function getDamagedStatNames(fData)
    local affectedAttributes = {}
    local affectedSkills = {}
    local names = {}

    fillAffectedStats(fData.attributes, affectedAttributes, fData.activeEffects, core.magic.EFFECT_TYPE.DrainAttribute)
    fillAffectedStats(fData.skills, affectedSkills, fData.activeEffects, core.magic.EFFECT_TYPE.DrainSkill)

    for statId in pairs(affectedAttributes) do
        addStatName(names, core.stats.Attribute.records, statId)
    end
    for statId in pairs(affectedSkills) do
        addStatName(names, core.stats.Skill.records, statId)
    end

    table.sort(names)
    return names
end

local function getStatDamageLines(fData)
    local damagedStats = getDamagedStatNames(fData)
    if #damagedStats == 0 then
        return nil
    end
    local lineBreaks = settings.lineBreaks or {}
    local every = lineBreaks.statDamage or 4
    local lines = wrapLines(damagedStats, every)
    lines[1] = l10n("followerTooltip_statDamage", { stats = lines[1] })
    return lines
end

return {
    {
        name = "name",
        order = 1,
        textColor = commonUI.Colors.DEFAULT_LIGHT,
        getText = getActorName,
    },
    {
        name = "role",
        order = 2,
        toggleKey = "class",
        getText = getActorRole,
    },
    {
        name = "summon",
        order = 3,
        toggleKey = "summon",
        getText = function(followerState)
            if followerState.isSummon ~= true then
                return nil
            end
            return l10n("followerTooltip_summon")
        end,
    },
    {
        name = "diseases",
        order = 4,
        toggleKey = "diseases",
        getLayout = function(_, followerData)
            local lines = getDiseaseLines(followerData, settings.diseaseVerbosity)
            if not lines then
                return nil
            end
            return damagedLinesLayout(lines)
        end,
    },
    {
        name = "statDamage",
        order = 5,
        toggleKey = "statDamage",
        getLayout = function(_, followerData)
            local lines = getStatDamageLines(followerData)
            if not lines then
                return nil
            end
            return damagedLinesLayout(lines)
        end,
    },
}
