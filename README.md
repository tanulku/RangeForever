# Range Forever

**The distance to your target, as a live number above your character or your target's nameplate. Made for WoW Forever.**

> **Release `1.0.0`:** Focused standalone range toolset plus the Killing Blow Alert, with curated ready-icon defaults for all 9 classes. If **Arsenal Forever** is also enabled, Range Forever prints a one-time reminder and pauses its counter, cast bar, and alerts automatically to avoid duplicates (with completely separate files, SavedVariables, frames, and slash commands). Looking for Fast Loot, Mount Trinket Swap, Item Lock, or the Floating World Crystal? Those live in **Arsenal Forever** (and the crystal/gathering bundle in **Spot Forever**).

## Features

- **Live distance counter**: a number such as `27 yd` that counts up and down as you or your target move. The game only tells addons "in range / out of range", so Range Forever checks your own spells, range-check items and interact distances 10 times a second, and estimates the distance between those checks.
- **On you, on the enemy, or both**: show the counter above your character, above your target's nameplate, or in both places. Use the `-` / `+` buttons to move the nameplate counter up or down. Automatically offsets above Nemesis rank markers when shown.
- **Colour bands** from the game's own range answers, so talents and buffs are always included:
  - **Blue**: in melee range
  - **Red**: the dead zone, inside your shots' minimum range
  - **Green**: your normal shots reach
  - **Gold**: only your longest shot reaches (bigger number with a glow)
  - **Grey**: nothing reaches
  - **White**: the game hides spell ranges
- **Ready icon**: drag up to 10 spells or spell macros into two rows of slots. Works for all 9 classes with curated defaults (preserving Hunter's longest-reach shot order), dual-purpose spells, point-blank AoE checks, and stance/form override updates. The icon shows the first one you can use on your target right now: in range, off cooldown and usable (hidden on dead targets).
- **Cast bar**: a small bar under your character while you cast or channel, with the spell name and time left. Hold **Shift** to drag it mid-cast.
- **Killing blow alert**: a banner and a bell when you kill an enemy player.
- **Light on memory and CPU**: caches what doesn't change, reuses its tables, and unregisters events for disabled features so they idle at 0% CPU.

## Reading the number

- `45+`: the target is between 45 and 100 yards. Forever has no range checks in that gap, so the number starts counting once the target crosses an edge.
- `99+`: the target is more than 100 yards away.
- Switch back to a target within 60 seconds and its number resumes straight away.

## Settings

**Type `/rf` to open the settings at any time, even with the minimap button hidden.** You can also right-click the minimap button, use the AddOn Compartment entry, or open **Options > AddOns > Range Forever**.

- **When**: friendly targets and combat only.
- **Display**: colours, glow, "yd", cast bar, minimap button and size.
- **Position**: where the counter shows (above you, above the enemy, or both), its height above the enemy's nameplate, and unlock / reset for the counter and cast bar. Dragged near the middle of the screen, they snap to the centre.
- **Ready icon** (10 slots).
- **PvP**: Killing blow alert, bell sound, and Test button.

Every change applies at once.

## Killing blow alert

*Off by default.* Also on the **Options > AddOns > Range Forever** page.
- A **"Killing Blow!"** banner under your character, with the player's name when the game shows it, when you land the killing blow on an enemy player.
- **Play a sound** (on by default) rings the Northshire Abbey bell with it.
- **Test** shows the banner once, so you can see and hear it.
- How it knows: WoW Forever hides who killed whom in battlegrounds, so in PvP instances it reads your battleground scoreboard killing-blow count (with retried requests), and outside battlegrounds checks whether your lifetime **Total Killing Blows** statistic went up together with an honourable kill. Your teammates' kills and your pet's kills don't trigger it.
- `/rf kbdebug` prints what the game reports around kills, if you think it missed one.

## Commands

| Command | Effect |
| --- | --- |
| `/rf` | Open the settings |
| `/rf unlock` / `/rf lock` | Move the counter and cast bar / lock them |
| `/rf reset` | Put them back in their default spots |
| `/rf list` | Every range check for your current target |
| `/rf kbdebug` | Print what the game reports around kills, to check the killing blow alert |
| `/rf help` | List the commands |

## Credits

- Range-step idea and distance estimator adapted from **Good Range** by Andrii Zolotarenko (MIT).
- Range-check item IDs from **LibRangeCheck-3.0** (MIT).
- **Expressway Free** font by Typodermic Fonts (freeware).

---

## Source & License

- **Source & Changelog:** [https://github.com/tanulku/RangeForever](https://github.com/tanulku/RangeForever)
- **License:** [MIT License](https://github.com/tanulku/RangeForever/blob/main/LICENSE)
- **Support / Donations:** [Buy me a coffee on Ko-fi](https://ko-fi.com/tanulku)
