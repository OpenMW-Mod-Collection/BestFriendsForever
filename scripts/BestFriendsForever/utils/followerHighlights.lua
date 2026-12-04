---@omw-context player
local highlights = {}

---@class FollowerIconHighlight
---@field name string Unique registration name.
---@field predicate fun(followerState: table, followerData: table): boolean?

---@type table<string, FollowerIconHighlight>
local registrations = {}

---@param definition FollowerIconHighlight
function highlights.register(definition)
    if type(definition) ~= "table" then
        error("registerFollowerIconHighlight: definition must be a table", 2)
    end
    if type(definition.name) ~= "string" or definition.name == "" then
        error("registerFollowerIconHighlight: name must be a non-empty string", 2)
    end
    if type(definition.predicate) ~= "function" then
        error("registerFollowerIconHighlight: predicate must be a function", 2)
    end

    registrations[definition.name] = definition
end

---@param followerState table
---@param followerData table
---@return boolean
function highlights.any(followerState, followerData)
    for _, definition in pairs(registrations) do
        if definition.predicate(followerState, followerData) then
            return true
        end
    end
    return false
end

return highlights
