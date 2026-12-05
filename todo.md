- [ ] Rewrite the API docs
- [x] Add a subheader between name and content ([inspo](https://www.nexusmods.com/morrowind/mods/61078)). Settings:
  - [x] text size
  - [x] text color
  - [x] display
    - [x] level N
    - [x] class/creature type
    - [x] level N - class/creature type
- [x] Decouple injuries back. Injuries moved to BFFInjuries; BFF only downs followers.
- [x] Finish waitUntilCombatEnds and upDelay reordering
- [x] Merge followerHighlights.lua into icons file
- [x] Move `I.BestFriendsForever` assembly and built-in registrations to `ui/api`
- [x] Add right-sided presets
- [x] Disable parts of the settings when toggling features
  - [x] Per-key greying for bar dimensions, bar labels, and multi-checkboxes
  - [x] Gate the HUD groups behind the HUD master toggle
  - [x] Gate global feature groups behind their toggles
- [ ] Change negative fatigue method of keeping the follower down to the knockdown handler?

- [ ] Check compatibility with the Vivec Lighthouse quest?
- [ ] Bug: Follower refuses to come through a door. When leaving cell, they no longer treated as follower https://www.nexusmods.com/morrowind/mods/59384?tab=posts&comment_id=180735519



## 3.1 plans

- [ ] Expand downed bars
  - [ ] Status
    - [ ] In combat ("in combat", just special color)
    - [ ] On cooldown ("12s", special color)
    <!-- label is displayed only on the topmost bar -->
  - [ ] Color setting for downed bars
  - [ ] Shrink to 1 bar