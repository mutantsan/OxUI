# OxUI audit — 2026-12-22

Scope: all 25 Lua files (16,756 lines, uncommitted changes included), the toc, `build.sh`, README, changelog, and the saved variables in `WTF`. Replaces the audit of 2026-12-21; its notes that still hold are kept.
Method: read every file; syntax check (all 25 compile); bytecode scan for stray globals (none, only intended ones are set); read `OxUIDB.errors` and Blizzard's saved combat log filters. **Nothing here was run in-game**.

Tags: **[bug]** wrong behavior found in the code · **[risk]** works, but can hurt the player's setup · **[perf]** cost
for little gain · **[health]** code quality · **[ux]** settings and feel · **[idea]** improvement.
Confidence: *verified* = read in the code or in saved data; *suspected* = depends on how this client behaves.

---

## 1. Fixed 2026-12-22 (to check in-game)

1. **[bug]** Entering combat while unlocked left previews on. The combat lock now runs each part's `onLock`, as `/ox lock` does.
2. **[bug]** The combat log filter had one part where Blizzard's have two, the likely cause of the `ChatConfigFrame.lua:1992` error. New ones get an idle second part; existing ones are repaired at the next logout or reload.
3. **[bug]** Party debuffs were read directly, which is refused in combat. The client fills the row in combat now; out of combat OxUI's own row, with dispel colors, shows.
4. **[bug]** Restore Edit Mode backed up the current layout before looking for a backup. It only looks now, and clears `topBars`, `barsOffsetX`, `barBlock` and `barsHome`.
5. **[risk]** The filter takeover at logout is an option (Combat text, "Use OxUI's combat log filter", on by default). Off, or with the part off, your own filter is selected again.

## 2. Other bugs

**Frames and bars**
- **[bug]** A class panel you have dragged jumps when its top row appears or empties. Positions are saved by the top-left corner (`Core.lua:1328`), but the panel grows in height and relies on its bottom staying put (`Cooldowns.lua:417-435`). *verified*
- **[bug]** Cast bar size and weapon button size changed in combat are saved but not applied, and the window doesn't ask for a reload (`CastBar.lua:337`, `Poisons.lua:694`). The cast bar isn't protected, so its guard can go; the button should catch up after combat. *verified*
- **[bug]** Resizing while a target without power is shown leaves a gap under its health bar until you target something with power (`UnitFrames.lua:1449-1476`). *verified*
- **[bug]** `A.ShiftBars` changes the saved offsets before it knows Edit Mode accepted them (`ActionBars.lua:537-562`). *verified*
- **[bug]** Unit frames show first names only (`UnitFrames.lua:353`); nameplates and loot use the full name. *verified*
- **[bug]** Nameplates: setting "Your debuffs shown" to none leaves one icon on plates already up; the slider needs `A.NameplatesReadd` (`Options.lua:600`, `Nameplates.lua:479`, `641`). *verified*
- **[bug]** Nameplates: the debuff row sits at a fixed height, so large names overlap it (`Nameplates.lua:175`). *verified*

**Minimap**
- **[bug]** The clock and calendar buttons are hidden again on every loading screen, even with the day/night disc set to show (`Minimap.lua:38-52`). *verified*
- **[bug]** The disc is found by words like "moon" or "calendar" in any texture path, spell and item icons included (`Minimap.lua:57`). An addon button with such an icon is hidden and remembered. *verified*
- **[risk]** Other addons' coordinate frames are hidden with no list and no way back (`Minimap.lua:828`). *verified*

**Settings window**
- **[bug]** Pages are built once per session (`Options.lua:1020`). A frame hidden with `/ox hide` after the window was first opened isn't on Hide anything, though the README says so, and a new profile is missing from the dropdown until a reload. *verified*
- **[bug]** "Show hidden frames" doesn't refresh the ticks: buttons never call `refreshAll`. *verified*
- **[ux]** "Faded out of combat" only takes effect at the next game event; `A.CooldownsRefresh` doesn't call `fade()`. *verified*

**Smaller**
- **[bug]** The tooltip health bar is always crimson, whatever the theme (`Tooltip.lua:44`). The tracker's text colors, the combo gem setting and the level-up number ignore the flat themes too. *verified*
- **[bug]** Leveling up in cat or bear form labels the mana gain as energy or rage (`LevelUp.lua:198`). *verified*
- **[bug]** With red errors not hidden, OxUI switches them back on at every login, undoing an addon that silenced them (`Core.lua:1041`). *verified*
- **[bug]** With Chat off and Bug grabber on, creating the Errors tab restyles all of the chat for that session. *verified*

## 3. Risks to the player's setup

- **[risk]** Chat windows are matched by name and then emptied of their message types (`Chat.lua:78`): your own window called Guild, Group or Logs is wiped. The Logs tab is put back at every login even if you closed it. *verified*
- **[risk]** Edit Mode backups are account-wide and keyed by layout name only. Two characters with a same-named character layout share one, and Restore can write one over the other. *verified*
- **[risk]** Exports carry this machine's bar state (`barsAligned`, `barsHome`, `barBlock`, `topBars`, `barsOffsetX`) and `noPower`, `rxpThemeSet`. Add them to `NOT_EXPORTED` (`Core.lua:1592`). *verified*
- **[risk]** Migrations run on the active settings only, and `schema` isn't exported: inactive profiles and old strings are never migrated. Import doesn't check value types. *verified*
- **[risk]** Taint candidates to watch for ("action blocked" messages): `ApplySystemAnchor` called on mover reset, tracker heights set on Blizzard's frames, hiding the pet and possess bars. *suspected*
- **[risk]** English-only matching: herbs, veins, chests, class spells, "well fed", "Speed", enchant labels, "Blessing of". Loot is the exception and reads the client's own format strings. Only matters before sharing. *verified*

## 4. Performance

Nothing here was measured; ordered by how often it runs.

- **[perf]** Class panel: every one of its events (power ticks, auras, target health, usable) refreshes all cooldowns (`Cooldowns.lua:1085`). Mark dirty and refresh once per frame, and skip the power and health events. *verified*
- **[perf]** Action bars: each slot change restyles every button, about 28 `gsub` calls per keybind; the slot number is ignored (`ActionBars.lua:710`). *verified*
- **[perf]** Weapon button: every Shift press **and** release rescans the bags and rebuilds the list, for all classes (`Poisons.lua:741`). Only a rogue with known recipes needs it, and only with the list open. *verified*
- **[perf]** Minimap: the day/night search walks the whole map tree on every zone change; heavier with many Questie or gathering pins (`Minimap.lua:94`). *verified*
- **[perf]** When aura reads are blocked, `A.UnitAuras` tries every way again on each event. *verified*
- **[perf]** Buffs: a new closure and `pcall` per duration update (`showExact`). How often it runs is *suspected*.
- **[perf]** Meter: scans all globals twice after each loading screen while no meter is found (`Meter.lua:16`). *verified*

## 5. Code health and release

- **[health]** README is behind: no nameplates, combat text, highlighter or RestedXP theme; "four flat themes" (there are five, Neon is missing here and in the changelog); the weapon button is described as rogue-only. *verified*
- **[health]** Player-facing text mentions Claude (`Core.lua:577`, `956`, `Nameplates.lua:609`), and debug commands ship with it. Clean up before sharing. *verified*
- **[health]** `luaerrors` is missing from the default modules, so `/ox toggle luaerrors` falls through to the help until it has been switched in the settings (`Core.lua:258`, `1977`). *verified*
- **[health]** Baganator skin failures are silent: they print only with `A.debugSkins`, which nothing sets (`Skins.lua:502`). Send them to `A.LogError`. *verified*
- **[health]** Never read: `mode` (`XPBar.lua:31`). Stale comments: "75% asked for once" (ActionBars), "temporary Errors tab" (Chat), "drawer opens to the left" (Minimap). *verified*
- **[health]** Leftovers: `Interface/AmberUI-backup`, `AmberUI.lua(.bak)` in `WTF`, and the Envenom import in `Poisons.lua`, which can go once the Envenom addon does. *verified*
- **[health]** Rule that still holds: never read `A.Tune` at file load.

## 6. Settings and feel

- **[ux]** A cast bar taller than 16 px spills out of its slot in the class panel, toward the action bars: the slot and panel heights are fixed (`Cooldowns.lua:327`, `434`). *verified*
- **[ux]** "Text size" doesn't change the settings window itself. *verified*
- **[ux]** The campfire glow keeps its old height after the frame is resized. *verified*
- **[idea]** Delete profile asks you to type a name; a list would be safer.

## 7. Per part

| Part | State |
|---|---|
| Core | Sound base. Weak spots: exports and migrations (3). A retired frame may need a reload to come back, by design. |
| Unit frames | Resize gap, first names. Heal prediction, campfire glow, role and ready check marks untested. |
| Raid frames | No bugs found. Hooks Blizzard's compact frames, so a patch can break it. |
| Nameplates | Two debuff row bugs. Falls back to Blizzard's plates on an error. |
| Class panel | Jumps when dragged; refreshes too often. Swing timer is a best guess without a combat log. |
| Cast bar | Resize in combat. |
| Action bars | Shared backups, slot-change cost. |
| Combat text / log | Icons on hits are worked out from timing. |
| Loot | No bugs left that I know of. A failing roll card hands the roll back to Blizzard. Real group rolls and master loot untested. |
| Minimap | Disc and clock logic is the most fragile part of the addon. |
| Chat | Window matching by name (3). Depends on Blizzard's dock internals. |
| Tooltips | Bar color only. |
| Quest tracker | Walks Blizzard's internals; fixed colors in the flat themes. |
| XP bar | Fine. |
| Buffs | Fine, apart from the possible cost above. |
| Highlighter | No bugs found. English names; only the soft target lights up (client limit). |
| Weapons & consumables | Shift rescan; size in combat. |
| Character | Fine. English labels. |
| Level-up banner | Power label in forms. Untested at a real level-up. |
| Meter | Finds the meter by guessing from global names; `/ox meter Name` overrides. |
| Integrations | Silent Baganator failures. |
| Bug grabber | Works: it caught 1.2. |
| Settings window | Pages built once (2). |

## 8. Suggested order

1. The dragged class panel, settings pages that rebuild, sizes changed in combat.
2. Class panel, action bar and Shift-press costs.
3. Before sharing: README, mentions of Claude, chat window matching, exports.

To check in-game: unlock and pull a mob (with the class panel on, then off); click through the filters in the combat log settings; a party member with a debuff in combat; Restore Edit Mode twice in a row; drag the class panel and drop a self-buff; `/ox hide` with the settings already opened once.
