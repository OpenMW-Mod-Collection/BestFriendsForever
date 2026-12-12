---@diagnostic disable: undefined-field
---@omw-context player
local I = require("openmw.interfaces")
local self = require("openmw.self")

local CombatTracker = require("scripts.BestFriendsForever.utils.combatTracker")
local downedFollowers = require("scripts.BestFriendsForever.ui.api.downedFollowers")

local combatTracker
local followers = I.FollowerDetectionUtil.getFollowerList()

local function isPlayerGroupInCombat()
    local inCombat = false
    combatTracker.forEach(function(actor, targets)
        if actor.id == self.id or followers[actor.id] then
            inCombat = true
            return
        end

        for _, target in ipairs(targets) do
            if target.id == self.id or followers[target.id] then
                inCombat = true
                return
            end
        end
    end)
    return inCombat
end

local function onCombatLeave()
    if isPlayerGroupInCombat() then
        return
    end

    for _, follower in pairs(downedFollowers.get()) do
        if follower:isValid() then
            follower:sendEvent("BestFriendsForever_combatEnded")
        end
    end
end

local function setDownedCombatStatus(inCombat)
    for _, follower in pairs(downedFollowers.get()) do
        if follower:isValid() then
            follower:sendEvent("BestFriendsForever_setCombatStatus", inCombat)
        end
    end
end

local function onCombatEnter()
    if not isPlayerGroupInCombat() then
        return
    end

    print("Combat started with downed followers")
    setDownedCombatStatus(true)
end

local function notifyCombatants(data, eventName)
    local follower = data.follower
    local state = followers[follower.id]
    local leader = state and state.rootLeader or data.leader

    combatTracker.prune()
    combatTracker.forEach(function(actor)
        if actor.id ~= self.id and not followers[actor.id] then
            actor:sendEvent(eventName, {
                actor = actor,
                follower = follower,
                leader = leader,
            })
        end
    end)
end

local function followerDown(data, updateCombatStatus)
    downedFollowers.get()[data.follower.id] = data.follower
    if updateCombatStatus ~= false then
        data.follower:sendEvent(
            "BestFriendsForever_setCombatStatus",
            isPlayerGroupInCombat()
        )
    end
    notifyCombatants(data, "BestFriendsForever_followerDown")
end

local function followerUp(data)
    downedFollowers.get()[data.follower.id] = nil
    notifyCombatants(data, "BestFriendsForever_followerUp")
end

local function onFollowerListUpdated(data)
    followers = data
end

local function onLoad(data)
    downedFollowers.set(data.downedFollowers or downedFollowers.get())

    for _, downedFollower in pairs(downedFollowers.get()) do
        followerDown({ follower = downedFollower }, false)
    end

    -- The combat tracker is empty until the first OMWMusicCombatTargetsChanged
    -- arrives after load, so push the state saved at save time instead.
    setDownedCombatStatus(data.wasInCombat == true)
end

combatTracker = CombatTracker.new {
    onEnter = onCombatEnter,
    onLeave = onCombatLeave,
}

return {
    eventHandlers = {
        OMWMusicCombatTargetsChanged = combatTracker.onCombatTargetsChanged,
        BestFriendsForever_followerDown = followerDown,
        BestFriendsForever_followerUp = followerUp,
    },
    onFollowerListUpdated = onFollowerListUpdated,
    frame = function(dt)
        combatTracker.onUpdate(dt)
    end,
    onSave = function()
        combatTracker.prune()
        return {
            downedFollowers = downedFollowers.get(),
            wasInCombat = isPlayerGroupInCombat(),
        }
    end,
    onLoad = onLoad,
}
