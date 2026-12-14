# Range Forever

Shows the range to your target above your character, for WoW Forever (Interface 16001).

## What you see
- **A counting number**, for example `47 yd`, that follows the distance as you or the target move. Addons can only ask the game "is this in range of X?", so Range Forever checks a set of edges (your own spells, range-check items and the two interact distances) 10 times a second. Each time the target crosses an edge the exact distance is known, and between edges an estimator carries the number on from your speed, the target's speed and your position.
- A new target far away shows a lower bound such as `50+ yd` until it crosses its first edge, then counts. If its range bracket is 10 yards wide or less, it shows the middle straight away. `99+` means 99 yards or more.
- Switching back to a target you had in the last 60 seconds resumes its number straight away, even if you moved in the meantime. The remembered distance is checked against the live range checks first and dropped if it no longer fits.
- On Forever there are no range checks between about 50 yards and 100 yards (for a hunter, Sniper Shot and Hunter's Mark), so a target standing in that gap stays at `50+` until one of you moves across the 50-yard edge.
- **A ready icon** to the left of the number: the first of your 10 slots whose spell you can use on the target right now (see Ready icon slots below). It disappears when none can.
- **A small cast bar** under your character's feet while you cast (it fills) or channel (it empties). Instant abilities have no cast time, so they show nothing. The number uses the Expressway Free font, and the cast bar shows the spell name and time left, with a dark border and a blue gradient fill.
- **Colours** of the number, from the game's own range answers (so talents and buffs move the bands):
  - blue: a melee attack reaches (hunter: 0-5 yd)
  - red: the dead zone, inside your shots' minimum range with no melee attack reaching (5-8 yd)
  - green: your normal shots reach (8-41 yd with Hawk Eye 3/3; to 51 during the Sniper Shot buff)
  - gold: only your longest shot, Sniper Shot, reaches (41-51 yd); the number gets bigger with a thick outline, a bright glow and a wide gold halo (even with Glow off)
  - grey: nothing reaches
  - white: the game is hiding spell ranges right now

## Spells with a minimum range
Hunter shots such as Sniper Shot are in range only between their minimum and maximum. Range Forever uses them at both ends, so a 51-yard Sniper Shot gives an exact edge at 51 yards. Ranges are read from the game on every check, so talents (Hawk Eye) and temporary buffs (Sniper Shot's +10 yards) are always included.

## Settings
Type `/rf` to open the settings at any time, even with the minimap button hidden. You can also right-click the minimap button, or open Options > AddOns > Range Forever. Every change applies at once. The Options > AddOns page also has the Killing blow alert checkbox and its Test button.

| Option | What it does |
|---|---|
| Size | Scales the counter, icon and cast bar (60%-200%) |
| Place | Where the counter shows: **Above you** (default, the movable spot), **Above enemy** (above your target's nameplate) or **Both**. The nameplate counter needs enemy nameplates on; while your target has none, for example beyond nameplate range, the counter shows above you |
| Height above enemy | Moves the counter above your target's nameplate up (+) or down (-), 5 px per click |
| Colours | The colour bands above; off shows a white number |
| Glow | A soft glow behind the number, in its colour |
| Show "yd" | The small "yd" after the number |
| Cast bar | The bar under your character while you cast or channel |
| Minimap button | Shows the minimap button (on by default). Hidden, open the settings with `/rf` |
| Show the ready icon | The spell icon next to the number (see below) |
| Show on friendly targets | Off: the counter shows only on enemies |
| Only in combat | The counter shows only in combat (the cast bar still shows) |

### Extra tab
The **Extra** tab (top right of the settings window) holds experimental options.

| Option | What it does |
|---|---|
| Fast loot | Off by default. Takes everything from a corpse the moment you open it, without waiting for the loot window. Hold Shift (your auto loot key) to see the loot window instead. Addons can't open several corpses at once, so you still open each one |
| Killing blow alert | Off by default. A "Killing Blow!" banner under your character, when you land the killing blow on an enemy player. Forever keeps the combat log to itself and hides who killed whom in battlegrounds, so after each kill the alert checks whether your lifetime Total Killing Blows statistic went up (the method KillingBlow_Enhanced uses) together with an honourable kill; teammates' kills and pets don't trigger it. **Play a sound** (on by default) rings the Northshire Abbey bell with it. **Test** shows it once |
| Swap trinkets when mounted | On by default; does nothing until you drag a trinket (such as Carrot on a Stick) onto the upper or lower trinket slot. It goes on when you mount, and the trinket you wore goes back on when you dismount. The picks are saved per character. The game doesn't allow trinket swaps in combat, while dead, or while you cast or loot (for example when you click a herb from your mount and start gathering straight away), so a swap that has to wait happens the moment it can. Equipping an on-use trinket starts a 30 second cooldown on it |
| Swap back when I target an enemy | On by default. While mounted, targeting an enemy puts your own trinkets back on before the fight starts |
| Lock items with Alt+Right-click | On by default. Alt+Right-click an item in your bags to lock or unlock it; a padlock marks it and its tooltip says so. A locked item can't be sold to a vendor (one sold anyway, for example by a junk seller addon, is bought back at once) or destroyed (the delete popup closes and the item goes back to your bag). You can still move a locked item in your bags or to the bank. Locks are saved per character and cover every copy of the item. **Unlock all** clears them. Works in the game's own bags and in most bag addons. If BagItemLock is also installed, both lock on the same click: turn one of them off |

### World tab
| Option | What it does |
|---|---|
| Crystal on herbs, ore, chests and quest objects near me | On by default. A floating crystal, the game's own jewel, hangs over a useful object near you: a herb, an ore vein, a chest, or an object for a quest objective you haven't finished (also one named differently from the item it gives, such as "Crystallized Fel-Slime" for "Fel-Slime Crystal"). **Blue**: you can use it. **Red**: a herb or ore vein your skill is too low for (the game tells this once you're in reach). **Black**: a herb or ore vein whose profession you haven't learned. From a distance it shows faint; once you're close enough to use the object it turns bright. Its size never changes. Turn away and the game drops the object: the crystal stays where it was, faint, for 2 seconds while you stand still; moving ends it at once, and the same object back in that time takes it again. Loot the object and its crystal fades out over a moment, without the hold. Mailboxes and other objects get none; nothing shows in combat. Hover a useful object with the mouse, however far, and a see-through ring with a turning star marks it at the cursor. It marks the object your Interact key would use: while it's on, the game looks for that object in front of you as far as it allows (about 15 yards), also before you're in reach, and gives it a nameplate (the game's small interact icon shows above it); the game's interact icon over NPCs is hidden meanwhile. Your own settings for this are put back when you turn it off or log out, and never changed in combat |
| Play a sound when an object lights up | Off by default. A short ping each time the crystal lands on an object near you. Ticking it plays the ping once |
| Same object pings again after | 2 seconds by default (up to 5 minutes). Walking away from an object and back sooner than this stays quiet; other objects still ping. Greyed out while the sound is off |

## Ready icon slots
The icon next to the number suggests what to cast. In the settings window (right column) there are **10 slots**, like an action bar:
- **Drag spells** onto them from your spellbook or action bars. Any class, any spell: shots, melee abilities, heals, self-buffs.
- **Slot 1 comes first.** The icon shows the first slot whose spell you can use on your target right now: in range, off cooldown (the global cooldown doesn't count), usable (enough mana or rage, the right form) and the right kind of target (attacks on enemies, heals on friends). Melee abilities and hunter traps only count in real melee range.
- **Drag a slot onto another** to swap them. **Right-click** a slot to clear it.
- The slots start with up to 10 of your ranged attacks, longest reach first (Auto Shot is left out because it never has a cooldown). **Reset slots** brings that back, **Clear all** empties them.
- Saved per character, by spell name, so new ranks are picked up automatically.

## Moving it
Click **Unlock to move** in the settings (or left-click the minimap button, or `/rf unlock`), drag the blue boxes (the counter and the cast bar move separately), then lock it again. Dropped near the middle of the screen, each snaps to the centre. The positions are saved. You can also **Shift + drag** the cast bar while you cast, without unlocking. **Reset position** (or `/rf reset`) puts the counter back above your character and the cast bar under it.

## Minimap button
- Left-click: unlock / lock the indicator for dragging
- Right-click: settings
- Drag: move the button around the minimap

## Commands
| Command | Effect |
|---|---|
| `/rf` | Open the settings |
| `/rf unlock` / `/rf lock` | Drag the indicator / lock it again |
| `/rf reset` | Put the indicator back above your character |
| `/rf list` | The range bracket and every check with its answer for your current target |
| `/rf worlddebug` | Prints what the world crystal sees on the object near you (its kind, nameplate, in reach, lit, held) and the game settings it uses, and turns on a live trace of what it does (light on, in reach, crystal colour, sound, held, light off and why). Type it again to stop the trace |
| `/rf kbdebug` | Prints what the game reports around kills (kill events and your Total Killing Blows statistic), with times, to check the killing blow alert against the combat log |
| `/rf help` | List the commands |

## Install
Extract the `RangeForever` folder into `World of Warcraft/_forever_/Interface/AddOns/`, then restart the game or type `/reload`.

For development, symlink this folder into the same `AddOns` folder instead.

## Credits
The range-step idea, the interact distances and the distance estimator (`Estimator.lua`, adapted, with its MIT notice) come from Good Range by Andrii Zolotarenko (MIT, CurseForge project 1740353). The range-check item IDs come from LibRangeCheck-3.0 (MIT).
