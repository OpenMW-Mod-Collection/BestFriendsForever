# Best Friends Forever — agent notes

## Repo shape

- OpenMW 0.52+ Lua-only mod. `BestFriendsForever.omwscripts` is the authoritative entrypoint list; source lives under `scripts/BestFriendsForever/`. There is no build, test, lint, typecheck, codegen, or CI config.
- No `.esp`: `load.lua` (LOAD context) creates `bff_immortality` at runtime. Injuries live in the separate BFFInjuries addon.
- `BestFriendsForever.zip` is an ignored/untracked packaging artifact, not source. `.luarc.json` is also ignored and machine-local: it wires LuaLS to a Cod3x checkout and `omw_context_plugin.lua`.
- Follower Detection Util must load before BFF. `player.lua` checks `I.FollowerDetectionUtil.version >= 7` and `FollowerDetectionUtil.omwscripts`; failure logs and shows a popup via `utils/dependencyChecker.lua`. (README names the FDU mod version 3.1.)

## Contexts and wiring

- Every script starts with `---@omw-context ...`; editor diagnostics depend on it. Keep the annotation correct when adding files.
- MENU: `settingsPlayer.lua` (pages + player groups) and `settingsRenderers/*`. GLOBAL: `settingsGlobal.lua`, `global.lua` plus `globalHandlers/*`. PLAYER: `player.lua` lifecycle merger plus `playerHandlers/*` (combat, teleport, menu, repair UI, HUD). `ui/api.lua` is the only owner of `I.BestFriendsForever`; `ui/api/defaults/*` registers built-in menu buttons, tooltip fields, and icon suffixes through that public surface. `actor.lua` runs as NPC/CREATURE local script and only handles aggro switching.
- `global.lua` attaches/detaches `followerScripts/*` on `FDU_SyncFollowerList`; CUSTOM lines in `.omwscripts` do not by themselves give followers a module. It also dispatches `onSave`, `onLoad`, `onActivate`, `onUpdate`, and `onActorActive` to `globalHandlers/*`.
- New setting groups need a file in `settings/` **and** an entry in the explicit list in `settingsPlayer.lua` or `settingsGlobal.lua`. Section scope (`playerSection` vs `globalSection`) must match the script context; runtime reads are cached via `utils/settingsCache.lua`, so key/section renames must be updated at registration, cache, and readers.
- Renderer IDs (`SuperSlider6`, `SuperSelect3`, `SuperColorPicker2`, `*_V1`) are referenced by other mods via `InstalledSettingsRenderers`; don't rename them casually. UI strings live only in `l10n/BestFriendsForever/en.yaml`; cross-context messages use `BestFriendsForever_*` events.

## Gotchas and verification

- `global.lua` passes `ResyncAll` to `settingsCache.new` before assigning it, so toggling settings does not currently resync follower scripts; script attachment happens on the FDU list event. Account for this when changing toggle behavior.
- `playerHandlers/teleport.lua:frame` gates HUD updates behind a 0.1 s teleport cooldown via `player.lua:onUpdate`, so a HUD `pollingRate` below 0.1 s does not increase update frequency.
- `followerScripts/immortality.lua` applies `waitUntilCombatEnds` and `upDelay` sequentially: the combat wait ends first, then the delay ticks. `waitingForCombatEnd` is saved for this; old saves without it infer the combat wait from `revivalTimeRemaining == nil`.
- Save/load state lives in `onSave/onLoad` of `playerHandlers/combat.lua` (merged by `player.lua`), `actor.lua`, `globalHandlers/*` (merged by `global.lua`), and `followerScripts/teleport.lua`; keep `data or {}` defaults for old saves when adding state.
- Raw UI mutators and follower icon highlight predicates are runtime-only registrations; external player scripts must re-register them after load. Raw Element handles are invalidated when BFF rebuilds its UI. `I.BestFriendsForever` is version 8 and exposes `registerFollowerIconHighlight`.
- Player handlers must not return an `interface` table; `player.lua` asserts this. Add public members in `ui/api.lua` and built-in registrations in `ui/api/defaults/*`.
- No automated verification exists. Check changes in-game with OpenMW + FDU, on both a new game and an existing save; `docs/API.md` is the public interface contract implemented by `ui/api.lua`.
