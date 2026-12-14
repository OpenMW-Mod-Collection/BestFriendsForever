---@diagnostic disable: undefined-field, param-type-mismatch, redundant-parameter, assign-type-mismatch, redundant-return-value
---@omw-context local
local self = require("openmw.self")
local core = require("openmw.core")
local I = require("openmw.interfaces")
local storage = require("openmw.storage")
local async = require("openmw.async")
local types = require("openmw.types")

local settingsCache = require("scripts.BestFriendsForever.utils.settingsCache")
local spellcastRecordDecoder = require("scripts.BestFriendsForever.utils.spellcastRecordDecoder")

local immortalitySection = storage.globalSection("SettingsBestFriendsForever_immortality")
local l10n = core.l10n("BestFriendsForever_messages")
local selfName = self.type.records[self.recordId].name
local SCRIPT_PATH = "scripts/BestFriendsForever/followerScripts/immortality.lua"
local settings
local selfEffects = types.Actor.activeEffects(self)
local health = self.type.stats.dynamic.health(self)
local fatigue = self.type.stats.dynamic.fatigue(self)
local eventData = {
    follower = self,
    leader = nil,
}
local dead = types.Actor.isDead(self)
local down = false
local leader
local reviveTimerStarted = false
local revivalTimeRemaining
local waitingForCombatEnd = false
local combatActive -- nil = not reported since load; true/false = reported
local pendingInstantLoss = 0

local HEALTH_DAMAGE_EFFECTS = {
    [core.magic.EFFECT_TYPE.FireDamage] = true,
    [core.magic.EFFECT_TYPE.FrostDamage] = true,
    [core.magic.EFFECT_TYPE.ShockDamage] = true,
    [core.magic.EFFECT_TYPE.DamageHealth] = true,
    [core.magic.EFFECT_TYPE.DrainHealth] = true,
    [core.magic.EFFECT_TYPE.AbsorbHealth] = true,
    [core.magic.EFFECT_TYPE.Poison] = true,
    [core.magic.EFFECT_TYPE.SunDamage] = true,
}

----------------------------------------------------------------------
-- Main
----------------------------------------------------------------------

local function isCommanded()
    local hasEffect = selfEffects:getEffect(core.magic.EFFECT_TYPE.CommandCreature).magnitude > 0
        or selfEffects:getEffect(core.magic.EFFECT_TYPE.CommandHumanoid).magnitude > 0
    return hasEffect and settings.ingoreCommanded
end

local function setDownState(newState)
    if newState == down then
        return
    end

    down = newState
    local eventName = down
        and "BestFriendsForever_followerDown"
        or "BestFriendsForever_followerUp"
    self:sendEvent(eventName, eventData)
    core.sendGlobalEvent(eventName, eventData)
    if leader then
        leader:sendEvent(eventName, eventData)
    end
end

local function selfDown()
    reviveTimerStarted = false
    revivalTimeRemaining = nil
    waitingForCombatEnd = settings.waitUntilCombatEnds == true
    health.current = 10000
    setDownState(true)
    leader:sendEvent("ShowMessage", {
        message = l10n("msg_followerDown", { npc_name = selfName }),
    })
end

local function revive()
    if dead then
        return
    end

    reviveTimerStarted = false
    revivalTimeRemaining = nil
    waitingForCombatEnd = false
    setDownState(false)

    self:enableAI(true)
    health.current = settings.threshold
    fatigue.current = 1

    -- stop combat because if immortality was triggered due to infighting
    -- they would have a chance to remove their aggro
    I.AI.removePackages("Combat")
end

local function startRevivalDelay()
    if revivalTimeRemaining == nil then
        revivalTimeRemaining = math.max(0, settings.upDelay or 0)
    end
end

-- "Wait for combat" and "getting up delay" are sequential, not alternatives.
local function finishCombatWait()
    waitingForCombatEnd = false
    startRevivalDelay()
end

local function setCombatStatus(status)
    -- don't loop please
    local target = I.AI.getActiveTarget("Combat")
    if target and target.id == leader.id then
        -- resolve "unknown" so we don't hang
        if combatActive == nil then
            combatActive = false
        end
        return
    end

    combatActive = status
    if not down then
        return
    end

    if status then
        -- If combat resumes during the getting-up delay, pause that delay and
        -- wait for combat to end again.
        if settings.waitUntilCombatEnds and not waitingForCombatEnd then
            waitingForCombatEnd = true
        end
    else
        finishCombatWait()
    end
end

local function onCombatEnded()
    combatActive = false
    finishCombatWait()
end

local function worstCaseHealthLoss(options)
    local record = spellcastRecordDecoder.getMagicRecord(options)
    if not record or not record.effects then
        return 0
    end

    local effectIdByIndex = {}
    for _, effect in ipairs(record.effects) do
        local index = effect.index
        if index ~= nil then
            effectIdByIndex[index] = effect.id
        end
    end

    local loss = 0
    for id, effect in ipairs(options.effects or {}) do
        -- what the fuck is this API decision
        local idx
        if type(effect) == "number" then
            idx = effect
            effect = record.effects[id]
        else
            idx = effect.index
        end

        local effectId = effectIdByIndex[idx]
        if effectId and HEALTH_DAMAGE_EFFECTS[effectId] then
            local magnitude = effect.magnitudeMax or effect.magnitudeMin or 0
            if magnitude > 0 then
                loss = loss + magnitude
            end
        end
    end

    return loss
end

local function onUpdate(dt)
    if dead then
        return
    end

    pendingInstantLoss = 0

    if not down then
        if health.current < settings.threshold
            and health.current < health.modified
            and not isCommanded()
        then
            selfDown()
        end
        return
    end

    health.current = 10000
    fatigue.current = -100

    if not reviveTimerStarted then
        self:enableAI(false)
        reviveTimerStarted = true
    end

    if waitingForCombatEnd and (not settings.waitUntilCombatEnds or combatActive == false) then
        finishCombatWait()
    end

    if not waitingForCombatEnd then
        startRevivalDelay()
        if revivalTimeRemaining then
            revivalTimeRemaining = revivalTimeRemaining - dt
            if revivalTimeRemaining <= 0 then
                revive()
            end
        end
    end
end

local function onDeath()
    dead = true
    if down then
        setDownState(false)
    end
    core.sendGlobalEvent("BestFriendsForever_detachScript", {
        actor = self,
        script = SCRIPT_PATH,
    })
end

local function onSave()
    return {
        down = down,
        leader = leader,
        reviveTimerStarted = reviveTimerStarted,
        revivalTimeRemaining = revivalTimeRemaining,
        waitingForCombatEnd = waitingForCombatEnd,
    }
end

local function onLoad(data)
    data = data or {}
    down = data.down or down
    leader = data.leader or leader
    reviveTimerStarted = data.reviveTimerStarted or reviveTimerStarted
    revivalTimeRemaining = data.revivalTimeRemaining or revivalTimeRemaining
    eventData.leader = data.leader or leader

    if data.waitingForCombatEnd ~= nil then
        waitingForCombatEnd = data.waitingForCombatEnd
    elseif down and settings.waitUntilCombatEnds and revivalTimeRemaining == nil then
        -- Old saves with "wait for combat end" had no getting-up timer yet.
        waitingForCombatEnd = true
    end

    if revivalTimeRemaining == nil and reviveTimerStarted and not settings.waitUntilCombatEnds then
        startRevivalDelay()
    end
end

-- Initialization
settings = settingsCache.new(immortalitySection, async)

I.Combat.addOnHitHandler(function(attack)
    if down then
        return false
    end

    if not attack.successful or not attack.damage.health or dead then
        return
    end

    -- for some reason the hit handler doesn't get detached together with the script
    local followerList = I.FollowerDetectionUtil.getFollowerList()
    local stillFollowing = followerList[self.id] and followerList[self.id].followsPlayer
    local lethalDamage = attack.damage.health > health.current - settings.threshold
    local dontDown = lethalDamage and not isCommanded() and stillFollowing

    if dontDown then
        selfDown()
        return false
    end
end)

I.SpellCasting.addApplyMagicEffectsHandler(function(options)
    if down or dead or isCommanded() then
        return
    end

    local loss = worstCaseHealthLoss(options)
    if loss <= 0 then
        return
    end

    if health.current - (pendingInstantLoss + loss) < settings.threshold then
        selfDown()
        return false
    end

    pendingInstantLoss = pendingInstantLoss + loss
end)

return {
    engineHandlers = {
        onUpdate = onUpdate,
        onInit = function(data)
            data = data or {}
            leader = data.leader
            eventData.leader = leader
        end,
        onSave = onSave,
        onLoad = onLoad,
    },
    eventHandlers = {
        BestFriendsForever_setCombatStatus = setCombatStatus,
        BestFriendsForever_combatEnded = onCombatEnded,
        Died = onDeath,
    },
    interfaceName = "BestFriendsForever",
    interface = {
        setDownState = setDownState,
        isDown = function() return down end
    },
}
