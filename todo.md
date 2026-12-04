- [ ] Rewrite the API docs
- [ ] Add a subheader between name and content ([inspo](https://www.nexusmods.com/morrowind/mods/61078)). Settings:
  - [ ] text size
  - [ ] text color
  - [ ] display
    - [ ] level
    - [ ] class/creature type
    - [ ] level - class/creature type
- [x] Decouple injuries back. Injuries moved to BFFInjuries; BFF only downs followers.
- [x] Finish waitUntilCombatEnds and upDelay reordering
- [x] Merge followerHighlights.lua into icons file
- [x] Move `I.BestFriendsForever` assembly and built-in registrations to `ui/api`
- [ ] Add right-sided presets

- [ ] Check compatibility with the Vivec Lighthouse quest?
- [ ] Bug: Follower refuses to come through a door. When leaving cell, they no longer treated as follower https://www.nexusmods.com/morrowind/mods/59384?tab=posts&comment_id=180735519



## 3.1 plans

- [ ] Expand downed bars
  - [ ] Status
    - [ ] In combat (no text, just special color)
    - [ ] On cooldown ("12s", special color)
    - [ ] On which bar it's displayed (none, specific, all)
  - [ ] Color setting for downed bars
  - [ ] Shrink to 1 bar