# Best Friends Forever - Follower HUD and QoL (OpenMW)

What if I said that your followers don't have to feel like a burden? That you can get modern follower experience in this fossil of a game?

What initially started as "[Attend Me](https://www.nexusmods.com/morrowind/mods/51232), but less laggy" gradually evolved into something far greater. While still somehow being less laggy :D

In short, BFF's features can be split into 3 groups:

1. Utility Scripts
    - **Teleportation** - your followers will teleport to you anywhere and everywhere
    - **Catch Up** - your followers will always keep up with you
    - **Immortality** - instead of dying, your followers will fall on the ground until the end of combat
    - **Call keybind** - will teleport all your followers to you. Usually, out of your way
    - **Ward** - automatic disease curing and stat restoration (cheat zone, disabled by default)
2. Follower HUD
    - Health, fatigue and magicka bars
    - Hand drawn custom follower icons
    - Icon with selected weapon, spell or enchantment when in combat
    - Tooltips with current diseases and damaged stats
3. Interaction Menu
    - **Companion Share** - with anyone
    - **Repair Gear** - opens repair menu only with follower's gear
    - **Stats Window** - with the exact stats they have
    - **Wait** - pause follower from following you, until the next interaction with them

Each feature, as always, as configurable as reasonably possible.

<div align="center">

<img src="media/hud.png">

</div>

## Compatibility

Safe to install or update mid-playthrough. When removing the mod, make sure no follower is currently downed and they don't have a speed boost.

Should be compatible with anything. Though Immortality and Teleport modules might break certain scripted events. If you encounter this, use script blacklist and let me know about the issue so I could add a rule to the default config.

### Builtin Support

Script blacklist:

- [Loafy's Necromancy - Reanimate Dead](https://www.nexusmods.com/morrowind/mods/58901) by TheLoafyOne
- [Water Life](https://www.nexusmods.com/morrowind/mods/42417) by abot
- [Inquisitive Guards](https://www.nexusmods.com/morrowind/mods/46538) by RubberMan
- [Morrowind Comes Alive](https://www.nexusmods.com/morrowind/mods/6006) by Neoptolemus and Morrowind community
- [Death and Taxes](https://www.nexusmods.com/morrowind/mods/58469) by Mollware
- [Vivec Lighthouse Keeper - Questline](https://www.nexusmods.com/morrowind/mods/52120) by Dillonn241
- Some TR NPCs

Unique icons:

- [Biz'Kuitz Blissful Mind - Alfiq Scholar Companion](https://www.nexusmods.com/morrowind/mods/59156) by 6moonless
- Julan, Ashlander Companion by Kateri
- [Tetra the Pack Guar](https://www.nexusmods.com/morrowind/mods/47928) by Tizzo
- Winnie the Guar from [Tamriel Rebuilt](https://www.nexusmods.com/morrowind/mods/42145)
- [Tamriel Rebuilt Introduction Quest - Help a Khajiit reach the City of Good People](https://www.nexusmods.com/morrowind/mods/50445) by Denis418

## FAQ / Troubleshooting

### I want maximum compatibility, but you mentioned Immortality and Teleport modules having issues. Can you elaborate on this topic?

If you're dead set on maximum compatibility, you don't need to get rid of them altogether - it's enough to disable these two modules for scripted actors in the settings. The toggles are at `Best Friends Forever > Blacklisting > Disable [Teleporting/Immortality] for Everyone with MWScripts`. Though, from personal experience, problematic cases are few and far between. And those that do happen, are easy to fix with console commands.

Alternatively, you can keep everything as is, eventually run into an issue and help me expand the default blacklist with new entries for everyone else. How to do it:

- Run `TFH` in the console
- Go to the problematic actor and check in the tooltip what script is attached to them
- Let me know about it

<div align="center">

<img src="media/scriptCheck.png">

</div>

### I want only the X feature from your mod. Can I disable everything else?

Yes. If something is not, let me know and if it's reasonable I'll add it.

### Does this mod work with X companion?

Yes, unless it's blacklisted in the settings.

### The HUD is rendering over my menus and I don't like it.

I get it, but I can't do anything about it without sacrificing functionality. To make a custom UI interactible, I have to draw it on the same layer as the rest of interactible windows.

## Requirements

Load Best Friends Forever as high as possible in the load order - before any mods that might alter melee damage calculations.

- OpenMW 0.52 or newer
- [Follower Detection Util](https://www.nexusmods.com/morrowind/mods/58053) version 3.1 - Load before BFF

## Recommended Mods

For an ultimate follower experience ;)

- [Friendlier Fire](https://www.nexusmods.com/morrowind/mods/57975)
- [Follower Commands](https://www.nexusmods.com/morrowind/mods/58818)
- [Fair Care](https://www.nexusmods.com/morrowind/mods/55293)

## API

The API is used mostly for adding new elements to the existing UI, altering the current UI if you're brave enough, and interacting with or reacting to downed followers.

See [docs/API.md](docs/API.md) for details.

## Credits

- **Sosnoviy Bor** - Author
- **butts** - Bulk of the follower icons and the initial idea for them
- **MrArrean** - Follower icon for Dra'Vashai
- **JaceyS** - Reference for the follower icons ([Big Icons](https://www.nexusmods.com/morrowind/mods/49662), [Jacey's Vector Icons](https://www.nexusmods.com/morrowind/mods/49914))
- **urm** - Main inspiration and many initial UI elements ([Attend Me](https://www.nexusmods.com/morrowind/mods/51232))
- **ownlyme** - Custom settings renderers and ideas
- **Hyacinth** - Ideas
- **atka** - Inspiration for the Call feature
- **Pirate443** - Inspiration for the UI design ([HUD Companion Health Bar](https://www.nexusmods.com/morrowind/mods/60242))

<div align="center">

*Powered by [Super Settings Renderers](https://www.nexusmods.com/morrowind/mods/59673) and [Drop-in Utils](https://www.nexusmods.com/morrowind/mods/60374)*

</div>
