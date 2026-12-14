# Best Friends Forever Public API

The API is used mostly for adding new elements to the existing UI, altering the current UI if you're brave enough, and interacting with or reacting to downed followers.

## Contents

- [Best Friends Forever Public API](#best-friends-forever-public-api)
  - [Contents](#contents)
  - [Events](#events)
    - [Immortality triggers](#immortality-triggers)
    - [Opening follower interaction menu](#opening-follower-interaction-menu)
  - [Interfaces](#interfaces)
    - [Downed followers](#downed-followers)
    - [Follower icons](#follower-icons)
      - [Adding new unique icons](#adding-new-unique-icons)
      - [Adding new conditional icons](#adding-new-conditional-icons)
      - [Presets](#presets)
    - [Follower icon highlights](#follower-icon-highlights)
    - [Tooltip fields](#tooltip-fields)
    - [Follower interaction menu](#follower-interaction-menu)
    - [Raw UI access](#raw-ui-access)
      - [Manually editing the UI](#manually-editing-the-ui)
      - [Adding UI mutators](#adding-ui-mutators)

## Events

### Immortality triggers

These events are sent when a follower enters or leaves the Downed state.

```lua
-- Scope: Follower's local script, its leader, and Global
-- Payload: { follower: Actor, leader: Actor }
BestFriendsForever_followerDown

-- Scope: Leader and Global; also the follower's local script when it dies
-- Payload: { follower: Actor, leader: Actor }
BestFriendsForever_followerUp
```

### Opening follower interaction menu

Player scripts can reopen the menu by sending `BestFriendsForever_openFollowerMenu` to the player with an FDU state payload:

```lua
-- Scope: Player
self:sendEvent("BestFriendsForever_openFollowerMenu", followerState)
```

## Interfaces

The current interface version is `9`.

Important:

- `followerState` is the state object from [Follower Detection Util](https://github.com/OpenMW-Mod-Collection/FollowerDetectionUtil)
- `followerData` is BFF's cached follower data. Its schema lives in `scripts/BestFriendsForever/ui/follower/widget.lua`

### Downed followers

`getDownedFollowers()` returns BFF's live table of the player's downed followers. BFF owns and updates the table, treat it as read-only.

```lua
-- Scope: Player
-- Returns: table<string, Actor>
I.BestFriendsForever.getDownedFollowers()
```

`updateDownState()` allows you to easily set follower's down state.

```lua
-- Scope: Follower
-- Payload: isDown = boolean
I.BestFriendsForever.setDownState(false)
```

`isDown()`, as the name implies, just returns you the current state of the follower.

```lua
-- Scope: Follower
-- Returns: boolean
I.BestFriendsForever.isDown()
```

### Follower icons

Icon packs live in `textures/bff/icons/<preset>/`. Built-in icons are authored at 64x64. Textures use `category_key` filenames.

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

#### Adding new unique icons

Unique icons need no API call: an `id_<recordId>` texture applies automatically to that record ID. Drop `id_<recordId>.png` (or `.dds`) into `textures/bff/icons/<preset>/` and it will be picked up.

#### Adding new conditional icons

Use `registerFollowerIconSuffix()` to bind a predicate to a `rule_<suffix>` texture.

```lua
-- Scope: Player
-- Payload: {
--   suffix: string,
--   rule: fun(actor: openmw.GObject): boolean|nil
-- }
I.BestFriendsForever.registerFollowerIconSuffix {
    suffix = "dwemer",
    rule = function(actor)
        local filter = "^dwemer"
        local record = actor.type.records[actor.recordId]
        return record.name:lower():find(filter) ~= nil
    end,
}
```

#### Presets

Presets are automatically detected from `textures/bff/icons/<preset>/` folder names. Presets do not have to be complete: missing textures fall back per key to the `default` preset, and a missing `background.png` falls back to the `default` preset's background.

### Follower icon highlights

`registerFollowerIconHighlight()` adds a predicate that can tint a follower icon's background red for "dangerous" conditions. BFF already handles diseases and stat damage, so use this for additional warnings.

Predicates are evaluated during each HUD update and the icon is highlighted when any returns true. Re-registering the same name replaces the previous predicate.

```lua
-- Scope: Player
-- Payload: { name: string, predicate: fun(followerState: FDUState, followerData: FollowerData): boolean|nil }
I.BestFriendsForever.registerFollowerIconHighlight {
    name = "MyMod_warning",
    predicate = function(followerState, followerData)
        return followerData.down
    end,
}
```

### Tooltip fields

`registerFollowerTooltipField()` adds information to BFF's follower tooltips. Give each field a unique `name` (duplicate names raise an error), optionally set a numeric `order` (default `100`; built-ins use `1`-`5`, decimals allowed), and provide exactly one of `getText` or `getLayout`. The tooltip is rebuilt when a field is added.

Built-in fields:

| Field        | Order |
| ------------ | :---: |
| `name`       |   1   |
| `role`       |   2   |
| `summon`     |   3   |
| `diseases`   |   4   |
| `statDamage` |   5   |

```lua
-- Scope: Player
-- Payload: {
--   name: string,
--   order: number?,
--   textColor: openmw.util.Color?,
--   visibleWhen: fun(followerState: FDUState, followerData: FollowerData): boolean|nil,
--   toggleKey: string?,    -- internal shortcut, ignore it
--   getText: fun(followerState: FDUState, followerData: FollowerData): string|nil?,
--   getLayout: fun(followerState: FDUState, followerData: FollowerData): openmw.ui.Layout|nil?,
-- }
-- Provide exactly one of getText or getLayout.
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
local I = require("openmw.interfaces")

-- Scope: Player
-- Payload: {
--   name: string,
--   order: number?,
--   textColor: openmw.util.Color?,
--   visibleWhen: fun(followerState: FDUState, followerData: FollowerData): boolean|nil,
--   toggleKey: string?,
--   getText: fun(followerState: FDUState, followerData: FollowerData): string|nil?,
--   getLayout: fun(followerState: FDUState, followerData: FollowerData): openmw.ui.Layout|nil?,
-- }
-- Provide exactly one of getText or getLayout.
I.BestFriendsForever.registerFollowerTooltipField {
    name = "MyMod_custom",
    order = 4.5,
    getLayout = function(followerState, followerData)
        return {
            type = ui.TYPE.Flex,
            props = { horizontal = true, gap = 4 },
            content = ui.content {
                {
                    template = I.MWUI.templates.textNormal,
                    props = { text = "Custom" }
                },
                {
                    template = I.MWUI.templates.textNormal,
                    props = { text = followerState.isSummon and "Summon" or "Follower" },
                },
            },
        }
    end,
}
```

### Follower interaction menu

The follower menu lets player scripts add new follower-specific actions in one central place without adding 100 new keybinds. Buttons run a function with the current follower state, can be registered at any time, and rebuild an open menu when added.

```lua
local ui = require("openmw.ui")

-- Scope: Player
-- Payload: {
--   name: string,
--   action: fun(followerState: FDUState),
--   visibleWhen: fun(followerState: FDUState): boolean?,
--   enabledWhen: fun(followerState: FDUState): boolean?,
--   closeAfterActivation: boolean?,
-- }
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

`visibleWhen` controls whether the button appears, `enabledWhen` controls wether the button is clickable. Both default to true. `closeAfterActivation = true` closes the menu without leaving the current UI mode. Button names are case-insensitively unique.

Built-in buttons:

| Button          | Enabled when                             |
| --------------- | ---------------------------------------- |
| Companion Share | Not a summon                             |
| My Stats        | Always                                   |
| Repair Gear     | Not a summon                             |
| Wait Here       | Not a summon, not under a Command effect |

### Raw UI access

`getRawUI()` returns fresh top-level tables each call. Their values are live BFF-owned objects. Element handles become invalid when BFF destroys and rebuilds the corresponding surface (a destroyed Element has `layout == nil`).

#### Manually editing the UI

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

`rebuildRawUI()` recreates the HUD and tooltip, and rebuilds the open follower menu. It reruns registered mutators.

`setPosSettings(x, y)` moves the HUD to the given screen coordinates and saves the position.

```lua
-- Scope: Player
I.BestFriendsForever.refreshRawUI()

-- Scope: Player
I.BestFriendsForever.rebuildRawUI()

-- Scope: Player
-- Params: x = number, y = number
I.BestFriendsForever.setPosSettings(x, y)
```

#### Adding UI mutators

`registerRawUIMutator()` reapplies raw changes after BFF rebuilds a surface. Each callback receives the matching section of `getRawUI()`. Registering the same name again replaces the previous mutator. Registration affects future rebuilds only, so call `rebuildRawUI()` afterward to restyle UI that already exists.

Mutators have no error isolation: an error propagates into BFF's build path. Keep them fast, and do not call `rebuildRawUI()` from inside a build callback.

```lua
-- Scope: Player
-- Payload: {
--   name: string,
--   afterHudBuild: fun(hud: table)?,
--   afterTooltipBuild: fun(hud: table)?,
--   afterMenuBuild: fun(menu: table)?,
-- }
I.BestFriendsForever.registerRawUIMutator {
    name = "MyMod_hudTint",
    afterHudBuild = function(hud) end,
    afterTooltipBuild = function(hud) end,
    afterMenuBuild = function(menu) end,
}
```

BFF currently uses these layout names in its HUD and menu surfaces:

| Surface                 | Layout names                                                                                                                                                                |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| HUD root                | `root`, `rootOuterPadding`, `rootFlexPadding`, `rootFlex`                                                                                                                   |
| Follower widget         | `followerFlex_<actor.id>`, `followerFlex_V1`, `followex_V1_H1`, `followerFlex_Bars`, `followerName`, `followerSubheader`                                                    |
| Follower icons          | `followerIcon`, `followerIcon2`, `combatIcon`, `combatIcon2`, `followerIconSpacer`                                                                                          |
| Tooltip root and fields | `followerTooltip`, `followerTooltipOuterPadding`, `followerTooltipHorizontalPadding`, `followerTooltipFields`, `followerTooltip_<fieldName>`                                |
| Menu root               | `BestFriendsForever_FollowerMenu`, `followerMenuHeader`, `followerMenuSummon`, `followerMenuAction_<index>`, `followerMenuPrevious`, `followerMenuExit`, `followerMenuNext` |

The following mutator tints follower names after each HUD rebuild:

```lua
local I = require("openmw.interfaces")
local util = require("openmw.util")

I.BestFriendsForever.registerRawUIMutator {
    name = "MyMod_hudTint",
    afterHudBuild = function(hud)
        for _, widget in pairs(hud.followers) do
            local followerFlex = widget.layout and widget.layout.content.followerFlex_V1
            local name = followerFlex and followerFlex.content.followerName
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

local rawUI = I.BestFriendsForever.getRawUI()
if rawUI.menu.root then
    local button = rawUI.menu.actions["My Action"]
    local label = button and button.layout and button.layout.userData.textLayout
    if label then
        label.props.text = "Do the thing"
        button:update()
    end
end
```
