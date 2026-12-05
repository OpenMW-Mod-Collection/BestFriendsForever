---@diagnostic disable: param-type-mismatch, undefined-global, cast-local-type
---@omw-context player|global
-- Applies the dependency map from `settings/dependencies.lua` to the settings
-- page by writing renderer arguments through `I.Settings.updateRendererArgument`.
--
-- Mechanics worth knowing before changing this file:
-- * `updateRendererArgument` re-renders a single row synchronously (the settings
--   page subscribes to the `Settings<group>Arguments` section). Storage callbacks
--   are synchronous, so this is a direct update with no timer and no frame cost.
-- * `Section::set` throws if a section is modified from inside its own callback.
--   We subscribe to `Settings<group>` and only ever write `Settings<group>Arguments`,
--   so the recursion guard is never hit.
-- * Group registration (`registerGroup`) rewrites every argument from the group
--   file, wiping anything we stored. That is why `init` must run after the group
--   files have been required, on every (re)registration.
-- * Arguments are replaced wholesale, never merged, so updates start from a
--   snapshot of the arguments declared in the group definition.
-- * A setting can be targeted by rules from more than one group (the HUD
--   master toggle gates the whole follower group, then the per-element rules
--   gate single rows). Every rule's result is kept as a contribution and the
--   target uses the merge, so re-evaluating one group cannot undo another's
--   disable. `true` wins; per-key tables union their disabled keys.
-- * `StorageSection:get` returns a read-only proxy for table values. That proxy
--   is a userdata (`type(v) == "userdata"`, metatable `__type = "ReadOnlyTable"`),
--   so rules that branch on `type(v) == "table"` would never see the value.
--   Always hand `when` a plain copy from `getCopy`.

local I = require("openmw.interfaces")
local storage = require("openmw.storage")
local async = require("openmw.async")

local dependencies = require("scripts.BestFriendsForever.settings.dependencies")

local M = {}

local function hasTrueValue(map)
    for _, value in pairs(map) do
        if value then
            return true
        end
    end
    return false
end

-- A rule may return false/nil, true, or a per-key table.
local function normalizeDisabled(value)
    if value == true then
        return true
    end
    if type(value) == "table" and hasTrueValue(value) then
        return value
    end
    return false
end

local function sameDisabled(left, right)
    if type(left) ~= "table" or type(right) ~= "table" then
        return left == right
    end
    for key, value in pairs(left) do
        if right[key] ~= value then
            return false
        end
    end
    for key, value in pairs(right) do
        if left[key] ~= value then
            return false
        end
    end
    return true
end

local function copyTable(source)
    local result = {}
    if type(source) == "table" then
        for key, value in pairs(source) do
            result[key] = value
        end
    end
    return result
end

-- Merge two `when` results: `true` wins over a per-key table, and per-key
-- tables union their disabled keys.
local function mergeDisabled(current, disabled)
    if current == true or disabled == true then
        return true
    end
    if type(disabled) ~= "table" then
        return current
    end
    if type(current) ~= "table" then
        return copyTable(disabled)
    end
    local merged = copyTable(current)
    for key, value in pairs(disabled) do
        if value then
            merged[key] = true
        end
    end
    return merged
end

local function setup(global)
    local section = global and storage.globalSection or storage.playerSection
    local groupSection = section("OmwSettingGroups")
    local rules = dependencies[global and "global" or "player"] or {}

    local known = {}          -- groupKey -> { settingKey = true }
    local settingKeys = {}    -- groupKey -> ordered list of setting keys
    local baseArguments = {}  -- groupKey -> { settingKey = argument declared in the group file }
    local applied = {}        -- groupKey -> { settingKey = last disabled value we wrote }
    -- (targetGroup -> settingKey -> ruleId -> last `when` result). Several
    -- groups can target the same setting (the HUD master toggle plus the
    -- per-element rules), so contributions are merged instead of overwritten.
    local contributions = {}

    local function loadGroup(groupKey)
        if known[groupKey] then
            return
        end
        local definition = groupSection:getCopy(groupKey)
        if not definition then
            return
        end
        known[groupKey] = {}
        settingKeys[groupKey] = {}
        baseArguments[groupKey] = {}
        applied[groupKey] = {}
        contributions[groupKey] = {}
        for settingKey, setting in pairs(definition.settings or {}) do
            known[groupKey][settingKey] = true
            settingKeys[groupKey][#settingKeys[groupKey] + 1] = settingKey
            baseArguments[groupKey][settingKey] = setting.argument
            applied[groupKey][settingKey] = false
        end
    end

    local function writeDisabled(groupKey, settingKey, disabled)
        if not (known[groupKey] and known[groupKey][settingKey]) then
            return
        end
        if sameDisabled(applied[groupKey][settingKey], disabled) then
            return
        end
        applied[groupKey][settingKey] = disabled

        local base = baseArguments[groupKey][settingKey]
        if disabled == false then
            -- Restore the argument exactly as the group file declared it (nil stays nil).
            I.Settings.updateRendererArgument(groupKey, settingKey, base)
        else
            local argument = copyTable(base)
            argument.disabled = disabled
            I.Settings.updateRendererArgument(groupKey, settingKey, argument)
        end
    end

    local function effectiveDisabled(groupKey, settingKey)
        local perRule = contributions[groupKey][settingKey]
        local disabled = false
        if perRule then
            for _, value in pairs(perRule) do
                disabled = mergeDisabled(disabled, value)
            end
        end
        return disabled
    end

    local function setContribution(groupKey, settingKey, ruleId, disabled)
        if not (known[groupKey] and known[groupKey][settingKey]) then
            return
        end
        local perRule = contributions[groupKey][settingKey]
        if not perRule then
            perRule = {}
            contributions[groupKey][settingKey] = perRule
        end
        perRule[ruleId] = disabled
        writeDisabled(groupKey, settingKey, effectiveDisabled(groupKey, settingKey))
    end

    local function applyGroup(groupKey)
        local groupRules = rules[groupKey]
        if not groupRules then
            return
        end
        local valueSection = section(groupKey)
        -- Copy each key at most once per pass: get() would return a read-only
        -- proxy, and rules need real tables they can index with type checks.
        local snapshot = {}
        local NIL = {}
        local function get(key)
            local value = snapshot[key]
            if value == nil then
                value = valueSection:getCopy(key)
                if value == nil then
                    value = NIL
                end
                snapshot[key] = value
            end
            if value == NIL then
                return nil
            end
            return value
        end
        for index, rule in ipairs(groupRules) do
            local disabled = normalizeDisabled(rule.when(get(rule.source), get))
            local ruleId = groupKey .. "#" .. index
            if rule.target then
                setContribution(groupKey, rule.target, ruleId, disabled)
            else
                local targetGroup = rule.targetGroup
                local keys = rule.targetKeys or settingKeys[targetGroup] or {}
                for _, key in ipairs(keys) do
                    setContribution(targetGroup, key, ruleId, disabled)
                end
            end
        end
    end

    for groupKey, groupRules in pairs(rules) do
        loadGroup(groupKey)
        for _, rule in ipairs(groupRules) do
            if rule.targetGroup then
                loadGroup(rule.targetGroup)
            end
        end
    end

    for groupKey in pairs(rules) do
        applyGroup(groupKey)
        -- Reset and preset applies fire one callback per key (or one with a nil
        -- key), so re-deriving the whole group is both correct and cheap.
        section(groupKey):subscribe(async:callback(function()
            applyGroup(groupKey)
        end))
    end
end

---@param global boolean true when called from the GLOBAL script
function M.init(global)
    setup(global == true)
end

return M
