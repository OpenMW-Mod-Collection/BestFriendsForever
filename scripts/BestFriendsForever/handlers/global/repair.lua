---@diagnostic disable: undefined-field, param-type-mismatch, need-check-nil
---@omw-context global
local types = require("openmw.types")
local I = require("openmw.interfaces")
local core = require("openmw.core")

local FDU = I.FollowerDetectionUtil
local l10n = core.l10n("BestFriendsForever_messages")

local session

local function notify(player, key)
    if not player:isValid() then
        return
    end
    player:sendEvent("ShowMessage", { message = l10n(key) })
end

local function itemCondition(item)
    local data = types.Item.itemData(item)
    local record = item.type.records[item.recordId]
    return data.condition, record.health or record.maxCondition, data
end

local function isRepairableGear(item)
    if not types.Weapon.objectIsInstance(item) and not types.Armor.objectIsInstance(item) then
        return false
    end
    local record = item.type.records[item.recordId]
    return record.health > 0
end

local function isDamaged(item, threshold)
    if not isRepairableGear(item) then
        return false
    end
    local condition, maxCondition = itemCondition(item)
    return condition < maxCondition and condition <= maxCondition * threshold
end

local function collectRepairTools(actor, source)
    local tools = {}
    for _, item in ipairs(types.Actor.inventory(actor):getAll(types.Repair)) do
        local condition, maxCondition = itemCondition(item)
        if condition > 0 and item.count > 0 then
            local record = item.type.records[item.recordId]
            tools[#tools + 1] = {
                item = item,
                source = source,
                recordId = item.recordId,
                originalCount = item.count,
                equipped = types.Actor.hasEquipped(actor, item),
                quality = record.quality or 0,
                maxUses = maxCondition or 0,
                remainingUses = condition or 0,
                weight = record.weight or 0,
            }
        end
    end
    return tools
end

local function selectTool(candidates, toolPreference)
    local primaryFields = {
        ["Highest Quality"] = "quality",
        ["Highest Max Uses"] = "maxUses",
        ["Highest Weight"] = "weight",
    }
    local primaryField = primaryFields[toolPreference]

    table.sort(candidates, function(a, b)
        local aPrimary = a[primaryField]
        local bPrimary = b[primaryField]
        if aPrimary ~= bPrimary then
            return aPrimary > bPrimary
        end

        if a.recordId == b.recordId and a.remainingUses ~= b.remainingUses then
            return a.remainingUses < b.remainingUses
        end

        local aTieBreak = a.weight / a.remainingUses
        local bTieBreak = b.weight / b.remainingUses
        if aTieBreak ~= bTieBreak then
            return aTieBreak > bTieBreak
        end

        return a.item.id < b.item.id
    end)
    return candidates[1]
end

local function maskPlayerItems(inventory, excludedId)
    local masked = {}
    for _, item in ipairs(inventory:getAll()) do
        if item.id ~= excludedId and isRepairableGear(item) then
            local condition, maxCondition, data = itemCondition(item)
            if condition < maxCondition then
                masked[#masked + 1] = { item = item, condition = condition }
                data.condition = maxCondition
            end
        end
    end
    return masked
end

local function toolTotal(entries)
    local total = 0
    for _, entry in ipairs(entries) do
        total = total + (entry.originalCount or 0)
    end
    return total
end

local function collectSurvivors(entries, source)
    local survivors = {}
    local total = 0
    for _, entry in ipairs(entries) do
        local item = entry.item
        if item:isValid() and item.count > 0 then
            local count = item.count
            survivors[#survivors + 1] = {
                item = item,
                count = count,
                equipped = entry.equipped,
                source = source,
            }
            total = total + count
        end
    end
    return survivors, total
end

local function allocateTools(playerEntries, followerEntries, sourcePreference)
    local playerSurvivors, playerSurviving = collectSurvivors(playerEntries, "player")
    local followerSurvivors, followerSurviving = collectSurvivors(followerEntries, "follower")
    local totalSurviving = playerSurviving + followerSurviving

    local playerOriginal = toolTotal(playerEntries)
    local followerOriginal = toolTotal(followerEntries)
    local playerClaim, followerClaim
    if sourcePreference == "Player First" then
        -- Player tools are consumed first, so follower is made whole from leftovers.
        followerClaim = math.min(totalSurviving, followerOriginal)
        playerClaim = totalSurviving - followerClaim
    else
        -- Follower tools are consumed first, so player is made whole from leftovers.
        playerClaim = math.min(totalSurviving, playerOriginal)
        followerClaim = totalSurviving - playerClaim
    end

    local toFollower = {}
    local toPlayer = {}
    local function assign(list, owner)
        for _, entry in ipairs(list) do
            local claim = owner == "player" and playerClaim or followerClaim
            local toOwner = math.min(entry.count, claim)
            local toOther = entry.count - toOwner
            if owner == "player" then
                playerClaim = playerClaim - toOwner
                followerClaim = followerClaim - toOther
            else
                followerClaim = followerClaim - toOwner
                playerClaim = playerClaim - toOther
            end

            local ownerList = owner == "player" and toPlayer or toFollower
            local otherList = owner == "player" and toFollower or toPlayer
            if toOwner == entry.count then
                ownerList[#ownerList + 1] = entry
            elseif toOther == entry.count then
                otherList[#otherList + 1] = { item = entry.item, count = entry.count, equipped = false, source = entry.source }
            else
                local moved = entry.item:split(toOther)
                ownerList[#ownerList + 1] = { item = entry.item, count = toOwner, equipped = entry.equipped, source = entry.source }
                otherList[#otherList + 1] = { item = moved, count = toOther, equipped = false, source = entry.source }
            end
        end
    end

    -- Allocate original-owner survivors first so objects stay put when possible.
    assign(followerSurvivors, "follower")
    assign(playerSurvivors, "player")

    return toFollower, toPlayer
end

local function restore()
    if not session then
        return
    end

    local current = session
    session = nil
    local complete = true
    local follower = current.follower
    local player = current.player
    local followerValid = follower:isValid()
    local playerValid = player:isValid()
    local itemsToUse = {}

    local toFollower, toPlayer = allocateTools(
        current.playerTools or {},
        current.followerTools or {},
        current.sourcePreference
    )

    if followerValid then
        local followerInventory = types.Actor.inventory(follower)
        for _, entry in ipairs(toFollower) do
            if entry.item:isValid() and entry.count > 0 then
                entry.item:moveInto(followerInventory)
                if entry.equipped then
                    itemsToUse[#itemsToUse + 1] = entry.item
                end
            else
                complete = false
            end
        end
    elseif #toFollower > 0 then
        complete = false
    end

    -- Tools allocated to the player are already in the player inventory.
    for _, entry in ipairs(toPlayer) do
        if not (entry.item:isValid() and entry.count > 0) then
            complete = false
        end
    end

    if followerValid then
        local followerInventory = types.Actor.inventory(follower)
        for _, borrowed in ipairs(current.borrowed) do
            if borrowed.item:isValid() and borrowed.item.count > 0 then
                borrowed.item:moveInto(followerInventory)
                if borrowed.equipped then
                    itemsToUse[#itemsToUse + 1] = borrowed.item
                end
            else
                complete = false
            end
        end
    else
        complete = false
    end

    if followerValid then
        for _, item in ipairs(itemsToUse) do
            if item:isValid() then
                core.sendGlobalEvent("UseItem", { object = item, actor = follower })
            end
        end
    end

    for _, entry in ipairs(current.masked) do
        if entry.item:isValid() and entry.item.count > 0 then
            types.Item.itemData(entry.item).condition = entry.condition
        end
    end

    if not complete then
        notify(current.player, "msg_repairRestoredPartial")
    end
end

local function openRepair(data)
    if session then
        restore()
    end

    local follower = data.follower
    local player = data.player
    if not follower:isValid() or not player:isValid() then
        return
    end

    local followers = FDU.getFollowerList()
    if not followers[follower.id] then
        return
    end

    local settings = data.settings
    local threshold = settings.threshold / 100
    local allInventory = settings.scope == "All Inventory"
    local sourcePreference = settings.toolSource
    local toolPreference = settings.toolPreference

    local playerInventory = types.Actor.inventory(player)
    local followerInventory = types.Actor.inventory(follower)

    local eligible = {}
    for _, item in ipairs(followerInventory:getAll()) do
        if isDamaged(item, threshold) then
            local equipped = types.Actor.hasEquipped(follower, item)
            if allInventory or equipped then
                eligible[#eligible + 1] = { item = item, equipped = equipped }
            end
        end
    end
    if #eligible == 0 then
        notify(player, "msg_repairNoGear")
        return
    end

    local playerTools = collectRepairTools(player, "player")
    local followerTools = collectRepairTools(follower, "follower")

    local merged = {}
    for _, entry in ipairs(playerTools) do
        merged[#merged + 1] = entry
    end
    for _, entry in ipairs(followerTools) do
        merged[#merged + 1] = entry
    end

    local tool = selectTool(merged, toolPreference)
    if not tool then
        notify(player, "msg_repairNoTool")
        return
    end

    local masked = {}
    if settings.hidePlayerDamaged then
        masked = maskPlayerItems(playerInventory, tool.item.id)
    end

    -- Move all follower repair tools into the player inventory so the full merged
    -- pool is available in the Repair UI (not just the initially selected tool).
    for _, entry in ipairs(followerTools) do
        if entry.item:isValid() and entry.item.count > 0 then
            entry.item:moveInto(playerInventory)
        end
    end

    local borrowed = {}
    for _, entry in ipairs(eligible) do
        if entry.item:isValid() then
            entry.item:moveInto(playerInventory)
            borrowed[#borrowed + 1] = { item = entry.item, equipped = entry.equipped }
        end
    end

    session = {
        player = player,
        follower = follower,
        borrowed = borrowed,
        masked = masked,
        tool = tool.item,
        sourcePreference = sourcePreference,
        playerTools = playerTools,
        followerTools = followerTools,
    }

    player:sendEvent("BestFriendsForever_repairGearReady", { tool = tool.item })
end

return {
    eventHandlers = {
        BestFriendsForever_repairGearOpen = openRepair,
        BestFriendsForever_repairGearClose = restore,
    },
    onSave = function()
        return { repairSession = session }
    end,
    onLoad = function(data)
        session = data.repairSession
        if session then
            restore()
        end
    end,
}
