# Changelog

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
