# Changelog

## 1.1.5 - Class Defaults Fix & CI (2026-12-30)

### Fixed
- **Default Priority Slots (`Priority.lua`):** `UnitClass` now reads the player's class token correctly (the previous `UnitClass and UnitClass("player")` form dropped the second return value), so auto-populated ready-icon slots use the Hunter range+melee defaults and `CLASS_DEFAULTS` again instead of falling back to generic ability scanning.

### Tooling
- **CI (`.luacheckrc` + cleanup):** Luacheck CI is green — declared missing WoW globals, moved `SlashCmdList`/`StaticPopupDialogs` to writable globals, and removed unused/shadowed locals with no behavior change.

## 1.1.4 - Ticker Display, Color Consistency & CI (2026-12-29)

### Optimized
- **Display & Aura Gating (`Display.lua`, `Range.lua`, `Core.lua`):** Converted `Display.lua` from a continuous per-frame `OnUpdate` to a `0.1 s` `C_Timer.NewTicker` + glide-only `OnUpdate`, gated `Range.lua` `UNIT_AURA("player")` via idempotent `SetActive(on)` driven by Display visibility, and cached `marker:IsShown()` once per `Pin()`.

### Changed & Tooling
- **Title Color (`RangeForever.toc`, `Core.lua`):** Standardized addon title and chat prefix to red + Forever gold (`|cffd93a3aRange|r |cffe7c45bForever|r`).
- **CI & Tests (`.luacheckrc`, `.github/workflows/ci.yml`, `tests/run.lua`, `.pkgmeta`):** Added `luacheck` CI, standalone unit tests wired into CI, and updated `.pkgmeta` ignores.

## 1.1.3 - Pipeline & CastBar Optimizations (2026-12-29)

### Optimized
- **Range 10 Hz Pipeline (`Range.lua`, `Priority.lua`, `Display.lua`):** Replaced per-tick `wipe()` on `shared` and `R.spellRange` with generation stamps, populated `R.spellRange` for all target spells to avoid duplicate range checks in `Priority:Pick`, and cached ready-icon picks driven by `SPELL_UPDATE_USABLE` (with a `0.5 s` fallback).
- **Estimator & Cast Bar (`Estimator.lua`, `CastBar.lua`):** Added `fit()` convergence early-exit and a `0.5 s` post-lock re-solve throttle in `Estimator`, and throttled `CastBar` `SetValue` updates to `30 Hz` (keeping start/end snaps immediate).

## 1.1.2 - Cast Bar Fix, Cleanup & Minimap Ring (2026-12-29)

### Fixed
- **Cast Bar Shift+Drag (`CastBar.lua`):** Forward-declared `eventsOn` so `MODIFIER_STATE_CHANGED` registers reliably for Shift+Drag mid-cast.

### Changed & Cleaned Up
- **Minimap Ring & Options (`Core.lua`, `Minimap.lua`, `Options.lua`):** Added default `minimapAngle = 150` to sit collision-free across the Forever addon ring, added `O:RefreshUnlock()`, removed duplicate subtitle setup, and updated stale comments and tooltip text.
- **Module Parity & Hygiene (`Estimator.lua`, `Display.lua`, `Range.lua`, `Priority.lua`):** Normalized `Estimator.lua` to LF and synced 1:1 with **Arsenal Forever** (scratch reuse, `dx * dx`, removed dead `aRate`/`anchor`), removed unused helpers/parameters, normalized tracked file modes to `100644`, and upgraded CI to `actions/checkout@v5`.

## 1.1.1 - Minimap Parity, Hardening & Performance Fixes (2026-12-29)

### Changed
- **Minimap & AddOn Compartment Parity (`Minimap.lua`, `Core.lua`):** Unified click handling (`HandleClick`) so **Left-click** opens settings and **Right-click** or **Shift+Left-click** unlocks/locks the indicator, matching the rest of the suite (with hidden-button compartment anchoring and live tooltip refresh).
- **Settings Layering (`Options.lua`):** Moved the `/rf` settings window from `DIALOG` to `MEDIUM` strata, added `O:Hide()`, guarded `"Reset slots"` while paused under **Arsenal Forever**, and enabled `TRILINEAR` texture filtering.

### Fixed & Optimized
- **Combat & Login Guards (`Core.lua`, `Range.lua`, `Display.lua`, `CastBar.lua`, `Priority.lua`):** Guarded `SetCVar` and `HideUIPanel` during combat lockdown, deferred `UNIT_AURA` login activation cleanly, applied settings before `Display:Refresh`, and ported performance caches, scaling guards, and font fallbacks from **Arsenal Forever**.

## 1.1.0 - Remove Killing Blow Alert (2026-12-25)

### Removed
- **Killing Blow Alert** (banner, Northshire Abbey bell, Blizzard AddOns toggles, `/rf` **PvP** section, and `/rf kbdebug`) — it now lives in standalone **Last Hit Forever** (and **Arsenal Forever**). Legacy `killAlert` and `killSound` SavedVariables keys are cleaned up automatically on login.

### Changed
- Rebalanced the `/rf` settings window into a more compact layout with a full-width **Position** section below the **When / Display** and **Ready icon** columns.

## 1.0.0 - Standalone relaunch (2026-12-24)

### Changed
- Full `1.0.0` release focused strictly on the range toolset (**Live Target Distance Counter**, colour bands, **10-slot Ready Icon**, **Compact Cast Bar**) and **Killing Blow Alert** (`/rf kbdebug`).
- Synced shared modules (`Range.lua`, `Priority.lua`, `Display.lua`, `CastBar.lua`, `KillingBlow.lua`) with **Arsenal Forever**:
  - Curated multi-class **Ready Icon** defaults for all 9 classes (preserving Hunter's longest-reach shot order), action-bar macro drag support, point-blank AoE radius checks, dual-purpose spell support, spell override resolution (`UPDATE_SHAPESHIFT_FORM`), toggle-cooldown guards (`isEnabled`), and automatic icon hiding on dead/corpse targets.
  - Cooldown caching, aura-storm range refresh throttling, friendly-target `nil`-item and pet-spell isolation, dynamic event isolation for the cast bar, nameplate listener, and `CURSOR_CHANGED`, and retried battleground scoreboard **Killing Blow Alert** detection.
- Simplified `/rf` settings to a single clean two-column page (moving **Killing Blow Alert** into **PvP**), added Blizzard **AddOn Compartment** support (`RangeForever_OnCompartment*`), and updated the addon and minimap icons to the finalized crosshair emblem (with neutral dark backdrop).
- Coordinated nameplate offset above both `NemesisForeverMarker` and `ArsenalNemesisMarker` (secret-value safe).

### Added
- **Arsenal Forever coexistence:** Separate folders, SavedVariables (`RangeForeverDB` / `RangeForeverCharDB`), frame names, slash commands, and AddOn Compartment globals ensure zero conflicts when installed alongside **Arsenal Forever**. When both addons are enabled, Range Forever prints a one-time login reminder and automatically pauses its counter, cast bar, events, and alerts to prevent duplicates.

### Removed
- **Fast Loot**, **Mount Trinket Swap**, **Item Lock**, and **Floating World Crystal** (including the **Extra** and **World** tabs and `/rf worlddebug`). Existing Range Forever settings carry over unchanged; any previously saved World Crystal CVars are restored on login when Arsenal Forever is not active. Users who want all-in-one features can use **Arsenal Forever**, and users who want gathering/crystal features standalone can use **Spot Forever**.

## 0.8.3-beta - Quest object names

### Fixed
- More quest objects are known by name: a plural in the objective ("Raptor Eggs" for "Raptor Egg", "Berries", "Leaves"), and what holds the item left out ("Bundle of Wood" for "Wood").

## 0.8.2-beta - Quest objects and fade out

### Fixed
- A gathered object no longer keeps its crystal for the usual hold time after the game drops it.
- Mount trinket swaps retry after casting, channeling, looting and bag updates.
- A quest object named differently from the item it gives now gets its crystal ("Crystallized Fel-Slime" for "Fel-Slime Crystal").

### Changed
- The crystal is held for 2 seconds instead of 3 when you turn away from an object.
- A looted object's crystal fades out over 0.8 seconds instead of vanishing at once.

## 0.8.0-beta - World crystal

### Changed
- **World** tab: the line of light is replaced by a **floating crystal**, the game's own jewel, over a useful object near you. **Blue** when you can use it, **red** when your skill is too low (the game tells this once you're in reach), **black** for a herb or ore vein whose profession you haven't learned. Faint from a distance, bright once you're close enough to use it. The coloured glow and the breathing are gone. The setting is now called **Crystal on herbs, ore, chests and quest objects near me**.
- Turn away and the game drops the object: the crystal stays where it was, faint, for 3 seconds while you stand still. Moving ends it at once. The same object back in that time takes the crystal again without a new ping.
- The game is asked to look for objects up to 30 yards (was 15). How far it really looks is up to the game: about 15 yards.

### Fixed
- A herb you can pick no longer flashes red for a moment while you pick it.
- **Mount trinket swap**: clicking a herb (or anything you gather) from your mount no longer leaves the mount trinket on. The game refuses the swap while you gather; it now waits until you've finished casting and looting, then puts your own trinkets back.

### Debug
- `/rf worlddebug`: the live trace says why the crystal went off, when it's held, and which colour it shows.

## 0.7.0-beta - World glow

### Added
- **World** tab: **Glow on herbs, ore, chests and quest objects near me**. A line of light with a golden core rises from a useful object near you, glowing in its colour (gold quest objective, green herb, orange ore, blue chest). Faint from up to 15 yards away; once you're close enough to use it, it turns bright and breathes. In reach, herbs and ore your skill is too low for turn to a still beam in soft red to orange. Hovering a useful object with the mouse, however far, marks it at the cursor.
- **Play a sound when an object lights up**, with **Same object pings again after** (2 seconds to 5 minutes).
- `/rf worlddebug`: what the world glow sees, and a live trace of what it does.

### Changed
- While the world glow is on, the game looks for interact objects all around you up to 15 yards and gives the one it picks a nameplate, and its interact icon over NPCs is hidden. Your own settings are put back when you turn the glow off or log out.

## 0.6.0-beta - Mount swap and item lock

### Added
- **Swap trinkets when mounted** (Extra tab): drag a trinket, such as Carrot on a Stick, onto the upper or lower trinket slot. It goes on when you mount, and the trinket you wore goes back on when you dismount. A swap blocked by combat or death happens as soon as it can.
- **Swap back when I target an enemy** (Extra tab): while mounted, targeting an enemy puts your own trinkets back on before the fight.
- **Item lock** (Extra tab): Alt+Right-click a bag item to lock it. A locked item can't be sold to a vendor or destroyed, and one sold anyway is bought back at once. Locked items can still be moved in your bags or to the bank.

### Changed
- The **Killing blow alert** settings moved from the General tab to the Extra tab, next to Looting.
- The General tab is reordered (When, Display, Position) and spaced out to fill the window, and the ready-icon slots line up with the buttons on the left.
- Ready-icon and mount trinket slots keep their frame when a spell or trinket is placed.
- Less work per update: the ready icon checks range and target type before cooldowns, spell ranges are re-read only for spells that can be range-checked, and the distance number no longer hides "yd" on every frame while there is no reading. About 80% less memory churn while a target is selected.

## 0.5.1-beta - Hotfix

### Fixed
- The distance estimator could place a standing target using crossings from before it last moved.
- Switching back to a recent target could give the counter a wrong speed for its next edge.
- In the dead zone, the number stays under the smallest minimum range among your shots.
- A slot whose spell couldn't be picked up (for example one you no longer know) could turn the next spell you dropped into a swap.
- Holding Shift no longer makes the cast bar's area catch the mouse while no cast bar shows.
- Changing any setting no longer resets the killing blow count between a kill and its statistic update.
- Fast loot no longer skips a second corpse opened right after the first.

### Removed
- **Hide friendly player names** (Extra tab): the game's own interface options already show or hide friendly player, pet and summon names. On the first login with this version, the name and nameplate settings it had changed are put back.

## 0.5.0-beta - Extra tab

### Added
- **Extra** tab (experimental) in the settings window: **Hide friendly player names**, with options to still show the names of guild, raid or party members, or friends.
- **Fast loot** (Extra tab): takes everything from a corpse the moment you open it.

### Changed
- The ready icon has 10 slots, in two rows of 5 (was 6). The settings window is a little taller.
- Settings window tidied: Unlock to move and Reset position line up with the buttons above them, and the ready-icon slots, Reset slots and Clear all are spaced evenly across their column.
- The settings window has two tabs, **General** and **Extra**, at the top right.

### Fixed
- A trap in the ready-icon slots showed at any distance; traps now only count in melee range.

## 0.4.0-beta - Counter on the nameplate

### Added
- **Place** setting: show the counter above you, above your target's nameplate, or both. Without a nameplate the counter shows above you.
- **Height above enemy** setting: `-` / `+` buttons move the counter above your target's nameplate down or up.
- Dragging the counter or the cast bar near the middle of the screen snaps it to the centre.
- **Minimap button** checkbox: hide the minimap button (open the settings with `/rf`; the AddOn list tooltip says so too).

### Changed
- The counter and the cast bar sit a little lower by default.
- Settings window reorganised: a new Position section (Place, Height above enemy, Unlock to move, Reset position), Size under the display checkboxes, and PvP under the ready icon.

## 0.3.0-beta - First public beta

First public release for WoW Forever.

### Added
- **Distance counter:** a whole-yard number above your character, from your spells, range-check items and interact distances, carried between edges by a distance estimator.
- **Colour bands:** blue in melee range, red in the dead zone, green where your shots reach, gold where only your longest shot reaches, grey beyond.
- **Ready icon:** 6 drag-and-drop slots; the icon shows the first spell you can use on your target right now.
- **Cast bar:** a small bar under your character while you cast or channel.
- **Killing blow alert:** an optional banner and bell when you land the killing blow on an enemy player.
- **Settings window**, minimap button and `/rf` commands.

### Changed
- Lower memory use: range checks run 10 times a second, with cached spell data and reused tables.
- Own look (Expressway font, blue gradient cast bar); DaylightUI is no longer needed.

### Fixed
- The counter no longer resumes a stale estimate after it was hidden (for example with "Only in combat").
- A new cast no longer briefly shows the previous cast's timer.
