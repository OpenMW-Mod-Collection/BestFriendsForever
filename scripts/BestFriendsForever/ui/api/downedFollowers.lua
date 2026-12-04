---@omw-context player

local state = {
    ---@type table<string, openmw.GObject>
    followers = {},
}

local downedFollowers = {}

---@return table<string, openmw.GObject>
function downedFollowers.get()
    return state.followers
end

---@param followers table<string, openmw.GObject>|nil
function downedFollowers.set(followers)
    state.followers = followers or {}
end

return downedFollowers
