---@omw-context player
local followerStats = require("scripts.BestFriendsForever.ui.followerStats")

return {
    name = "My Stats",
    action = function(followerState)
        followerStats.open(followerState)
    end,
    close = function()
        followerStats.close()
    end,
}
