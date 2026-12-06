# Best Friends Forever Public API

The API is used mostly for adding new elements to the existing UI, altering the current UI if you're brave enough and interacting/reacting to downed followers.

## Contents

- [Best Friends Forever Public API](#best-friends-forever-public-api)
  - [Contents](#contents)
  - [Events](#events)
    - [Immortality triggers](#immortality-triggers)
    - [Opening Follower Interation Menu](#opening-follower-interation-menu)
  - [Interfaces](#interfaces)
    - [Downed followers](#downed-followers)
    - [Follower icons](#follower-icons)
      - [Adding new Unique icons](#adding-new-unique-icons)
      - [Adding new Conditional icons](#adding-new-conditional-icons)
      - [Presets](#presets)
    - [Follower icon highlights](#follower-icon-highlights)
    - [Tooltip fields](#tooltip-fields)
    - [Follower Interaction Menu](#follower-interaction-menu)
    - [Raw UI access](#raw-ui-access)
      - [Manually editing the UI](#manually-editing-the-ui)
      - [Adding UI mutators](#adding-ui-mutators)

## Events

### Immortality triggers

These events get broadcasted when a follower enters or leaves the Downed state.

```lua
-- Scope: Player, Global, and the follower's local script
-- Payload: { follower: Actor, leader: Actor }
BestFriendsForever_followerDown

-- Scope: Player and Global
-- Payload: { follower: Actor, leader: Actor }
BestFriendsForever_followerUp
```

A downed follower that dies also broadcasts `BestFriendsForever_followerUp` as it leaves the downed state.

### Opening Follower Interation Menu

Player scripts can reopen the menu by sending `BestFriendsForever_openFollowerMenu` to the player with an FDU state payload:

```lua
-- Scope: Player
self:sendEvent("BestFriendsForever_openFollowerMenu", followerState)
```

## Interfaces

The current interface version is `8`.

### Downed followers

`getDownedFollowers()` returns BFF's live table of downed followers of the player. BFF owns and updates the table. Treat it as read-only.

```lua
-- Returns: table<string, Actor>
-- Scope: Player
I.BestFriendsForever.getDownedFollowers()
```

### Follower icons

Icon packs live in `textures/bff/icons/<preset>/`. Default icon resolution is 64x64. Textures use `category_key.png`:

| Category   | Used for                               |
| ---------- | -------------------------------------- |
| `class`    | NPC specialization fallback            |
| `creature` | Creature-type fallback                 |
| `summon`   | Summoned-creature fallback             |
| `id`       | Record ID, matched automatically       |
| `rule`     | Predicate conditions, first match wins |

Icons resolve in this order:

1. Unique IDs (`id_*`)
2. Conditional icons (`rule_*`)
3. Fallback icons (`creature_*`, `summon_*`, or `class_*`)

Only unique and conditional icon can be expanded.

#### Adding new Unique icons

Unique icons need no API call: an `id_<recordId>` texture applies automatically to that record ID. Just drop an image file in the 

#### Adding new Conditional icons

Use `registerFollowerIconSuffix()` to bind a predicate to a `rule_<suffix>` texture.

```lua
-- Scope: Player
-- Payload: { suffix: string, rule: fun(actor: Actor): boolean }
I.BestFriendsForever.registerFollowerIconSuffix {
    suffix = "animunculi",
    rule = function(actor)
        local filter = "^dwemer"
        local record = actor.type.records[actor.recordId]
        return record.name:lower():find(filter) ~= nil
    end,
}
```

#### Presets

Presets are automatically detected by `textures/bff/icons/<preset>/` folder name. They don't have to be complete - if no icon has been found, it will fallback to Default preset.

### Follower icon highlights

`registerFollowerIconHighlight()` adds a predicate that can turn a follower icon red for "dangerous" conditions. By default BFF uses it for notifying the player about diseases and stat damage. BFF evaluates predicates during each HUD update and highlights the icon when any predicate returns true. Re-registering the same name replaces the previous predicate.

```lua
-- Scope: Player
-- Payload: { name: string, rule: fun(actor: followerState, followerData): boolean }
I.BestFriendsForever.registerFollowerIconHighlight {
    name = "MyMod_warning",
    predicate = function(followerState, followerData)
        return followerData.down
    end,
}
```

- `followerState` is taken directly from [Follower Detection Util](https://github.com/OpenMW-Mod-Collection/FollowerDetectionUtil). Check its docs for details.
- `followerData` schema can be found in `scripts/BestFriendsForever/ui/follower/widget.lua` which keeps all relevant to BFF cached data about the follower.

### Tooltip fields

`registerFollowerTooltipField()` adds information to BFF's follower tooltips. Give each field a unique `name`, optionally set a numeric `order` (default `100`, built-ins use `1`-`5`, decimals allowed), and provide either `getText` or `getLayout` (only one of them is required, never both). Fields can be registered at any time.

`getText(followerState, followerData)` receives the FDU state and BFF's read-only follower data, and returns text or nil; nil hides the field.

```lua
-- TODO: add a payload schema
-- Scope: Player
I.BestFriendsForever.registerFollowerTooltipField {
    name = "MyMod_status",
    order = 100,
    getText = function(followerState)
        return followerState.isSummon and "Summon" or nil
    end,
}
```

Use `getLayout` when the field needs its own UI instead of text. It receives the same two arguments and returns an `openmw.ui.Layout` table or nil.

```lua
local ui = require("openmw.ui")

-- Scope: Player
-- TODO: add a payload schema
I.BestFriendsForever.registerFollowerTooltipField {
    name = "MyMod_custom",
    order = 5,
    getLayout = function(followerState, followerData)
        return {
            type = ui.TYPE.Flex,
            props = { horizontal = true, gap = 4 },
            content = ui.content {
                { template = I.MWUI.templates.textNormal, props = { text = "Custom" } },
                {
                    template = I.MWUI.templates.textNormal,
                    props = { text = followerState.isSummon and "Summon" or "Follower" },
                },
            },
        }
    end,
}
```

### Follower Interaction Menu

The follower menu lets player scripts add new follower-specific actions in one central place without adding 100 new keybinds. Buttons run a function with the current follower state, can be registered at any time, and rebuild an open menu when added.

```lua
-- TODO: add a payload schema
-- Scope: Player
I.BestFriendsForever.registerFollowerMenuButton {
    name = "My Action",
    action = function(followerState)
        ui.showMessage("You did an action on " .. followerState.actor.recordId)
    end,
    enabledWhen = function(followerState)
        return not followerState.isSummon
    end,
}
```

Button names are case-insensitively unique, so they can be overriden.

### Raw UI access

#### Manually editing the UI

`getRawUI()` returns fresh top-level tables each call. Their values are live BFF-owned objects. Element handles become invalid when BFF destroys and rebuilds the corresponding surface, a destroyed Element has `layout == nil`.

```lua
-- Scope: Player
-- Returns: {
--   hud = {
--     root = Element|nil,
--     tooltip = Element|nil,
--     followers = {
--       [actorId] = {
--         actor = GObject,
--         state = FDUState,
--         data = FollowerData,
--         layout = Layout
--       },
--     },
--     tooltipFields = Content,
--   },
--   menu = {
--     root = Element|nil,
--     state = FDUState|nil,
--     page = number,
--     buttons = { [layoutName] = Element },
--     actions = { [buttonName] = Element },
--   },
-- }
I.BestFriendsForever.getRawUI()
```

- `hud.tooltipFields` is the live tooltip Content keyed by field layout name.
- `menu.buttons` is keyed by layout name and includes navigation buttons.
- `menu.actions` is keyed by registered button name and includes only action buttons on the current page.

`getFollowerWidget(actorOrId)` returns the same entry as `getRawUI().hud.followers[id]`, or nil when the follower has no current HUD widget.

```lua
-- Scope: Player
-- Params: actorOrId = Actor|string
-- Returns: follower entry|nil
I.BestFriendsForever.getFollowerWidget(actorOrId)
```

`refreshRawUI()` calls `Element:update()` on the current HUD, tooltip, menu root, and menu buttons. It refreshes existing layout only, so it does not create child Elements.

`rebuildRawUI()` recreates the HUD and tooltip when the HUD is enabled, and rebuilds the open follower menu. It reruns registered mutators.

```lua
-- Scope: Player
I.BestFriendsForever.refreshRawUI()

-- Scope: Player
I.BestFriendsForever.rebuildRawUI()
```

#### Adding UI mutators

`registerRawUIMutator()` reapplies raw changes after BFF rebuilds a surface. Each callback receives the matching section of `getRawUI()`. Registering the same name again replaces the previous mutator. Registration affects future rebuilds only, so call `rebuildRawUI()` afterward to restyle UI that already exists.

Keep them fast and do not call `rebuildRawUI()` from inside a build callback. Please.

```lua
-- Scope: Player
I.BestFriendsForever.registerRawUIMutator {
    name = "MyMod_hudTint",
    afterHudBuild = function(hud) end,
    afterTooltipBuild = function(hud) end,
    afterMenuBuild = function(menu) end,
}
```

BFF currently uses these layout names in its HUD and menu surfaces:

- HUD root: `root`, `rootOuterPadding`, `rootFlexPadding`, `rootFlex`
- Follower widget: `followerFlex_<actor.id>`, `followerFlex_V1`, `followex_V1_H1`, `followerFlex_Bars`, `followerName`
- Tooltip root and fields: `followerTooltip`, `followerTooltipOuterPadding`, `followerTooltipHorizontalPadding`, `followerTooltipFields`, `followerTooltip_<fieldName>`
- Menu root: `BestFriendsForever_FollowerMenu`, `followerMenuHeader`, `followerMenuSummon`, `followerMenuAction_<index>`, `followerMenuPrevious`, `followerMenuExit`, `followerMenuNext`

The following mutator tints follower names after each HUD rebuild:

```lua
local I = require("openmw.interfaces")
local util = require("openmw.util")

I.BestFriendsForever.registerRawUIMutator {
    name = "MyMod_hudTint",
    afterHudBuild = function(hud)
        for _, widget in pairs(hud.followers) do
            local name = widget.layout.content.followerName
            if name then
                name.props.textColor = util.color.rgb(1, 0.4, 0.4)
            end
        end
    end,
}
```

The following renames a menu action button on the current page:

```lua
local I = require("openmw.interfaces")

local ui = I.BestFriendsForever.getRawUI()
if ui.menu.root then
    local button = ui.menu.actions["My Action"]
    if button then
        button.layout.content[1].content[2].props.text = "Do the thing"
        button:update()
    end
end
```
