---@diagnostic disable: need-check-nil, undefined-field
---@omw-context player
local I = require("openmw.interfaces")
local types = require("openmw.types")

---@param actor openmw.GObject
---@return boolean
local function isAnimunculus(actor)
    if not types.Creature.objectIsInstance(actor) then
        return false
    end
    local record = types.Creature.records[actor.recordId]
    return record.bloodType == 2 and record.soulValue == 0
end

-- Priority: slightly special. Order-dependent: first matching rule wins.
return {
    {
        suffix = "animunculi_summoned",
        rule = function(actor)
            return isAnimunculus(actor) and I.FollowerDetectionUtil.isSummon(actor)
        end,
    },
    {
        suffix = "animunculi",
        rule = isAnimunculus,
    },
    {
        suffix = "slave",
        rule = function(actor)
            if not types.NPC.objectIsInstance(actor) then
                return false
            end
            local record = types.NPC.records[actor.recordId]
            return record.class == "slave"
        end,
    },
}
