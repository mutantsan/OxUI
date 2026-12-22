# OxUI audit — 2026-12-22

Scope: all 25 Lua files (16,756 lines, uncommitted changes included), the toc, `build.sh`, README, changelog, and the saved variables in `WTF`. Replaces the audit of 2026-12-21; its notes that still hold are kept.
Method: read every file; syntax check (all 25 compile); bytecode scan for stray globals (none, only intended ones are set); read `OxUIDB.errors` and Blizzard's saved combat log filters. **Nothing here was run in-game**.

Tags: **[bug]** wrong behavior found in the code · **[risk]** works, but can hurt the player's setup · **[perf]** cost
for little gain · **[health]** code quality · **[ux]** settings and feel · **[idea]** improvement.
Confidence: *verified* = read in the code or in saved data; *suspected* = depends on how this client behaves.

---

## 1. Risks to the player's setup

- **[risk]** Chat windows are matched by name and then emptied of their message types (`Chat.lua:78`): your own window called Guild, Group or Logs is wiped. The Logs tab is put back at every login even if you closed it. *verified*
- **[risk]** Edit Mode backups are account-wide and keyed by layout name only. Two characters with a same-named character layout share one, and Restore can write one over the other. *verified*
- **[risk]** Exports carry this machine's bar state (`barsAligned`, `barsHome`, `barBlock`, `topBars`, `barsOffsetX`) and `noPower`, `rxpThemeSet`. Add them to `NOT_EXPORTED` (`Core.lua:1592`). *verified*
- **[risk]** Migrations run on the active settings only, and `schema` isn't exported: inactive profiles and old strings are never migrated. Import doesn't check value types. *verified*
- **[risk]** Taint candidates to watch for ("action blocked" messages): `ApplySystemAnchor` called on mover reset, tracker heights set on Blizzard's frames, hiding the pet and possess bars. *suspected*
- **[risk]** English-only matching: herbs, veins, chests, class spells, "well fed", "Speed", enchant labels, "Blessing of". Loot is the exception and reads the client's own format strings. Only matters before sharing. *verified*

## 2. Performance

Nothing here was measured; ordered by how often it runs.

- **[perf]** Class panel: every one of its events (power ticks, auras, target health, usable) refreshes all cooldowns (`Cooldowns.lua:1085`). Mark dirty and refresh once per frame, and skip the power and health events. *verified*
- **[perf]** Action bars: each slot change restyles every button, about 28 `gsub` calls per keybind; the slot number is ignored (`ActionBars.lua:710`). *verified*
- **[perf]** Weapon button: every Shift press **and** release rescans the bags and rebuilds the list, for all classes (`Poisons.lua:741`). Only a rogue with known recipes needs it, and only with the list open. *verified*
- **[perf]** Minimap: the day/night search walks the whole map tree on every zone change; heavier with many Questie or gathering pins (`Minimap.lua:94`). *verified*
- **[perf]** When aura reads are blocked, `A.UnitAuras` tries every way again on each event. *verified*
- **[perf]** Buffs: a new closure and `pcall` per duration update (`showExact`). How often it runs is *suspected*.
- **[perf]** Meter: scans all globals twice after each loading screen while no meter is found (`Meter.lua:16`). *verified*

## 3. Code health and release

- **[health]** README is behind: no nameplates, combat text, highlighter or RestedXP theme; "four flat themes" (there are five, Neon is missing here and in the changelog); the weapon button is described as rogue-only. *verified*
- **[health]** Player-facing text mentions Claude (`Core.lua:577`, `956`, `Nameplates.lua:609`), and debug commands ship with it. Clean up before sharing. *verified*
- **[health]** `luaerrors` is missing from the default modules, so `/ox toggle luaerrors` falls through to the help until it has been switched in the settings (`Core.lua:258`, `1977`). *verified*
- **[health]** Baganator skin failures are silent: they print only with `A.debugSkins`, which nothing sets (`Skins.lua:502`). Send them to `A.LogError`. *verified*
- **[health]** Never read: `mode` (`XPBar.lua:31`). Stale comments: "75% asked for once" (ActionBars), "temporary Errors tab" (Chat), "drawer opens to the left" (Minimap). *verified*
- **[health]** Leftovers: `Interface/AmberUI-backup`, `AmberUI.lua(.bak)` in `WTF`, and the Envenom import in `Poisons.lua`, which can go once the Envenom addon does. *verified*
- **[health]** Rule that still holds: never read `A.Tune` at file load.

## 4. Settings and feel

- **[ux]** A cast bar taller than 16 px spills out of its slot in the class panel, toward the action bars: the slot and panel heights are fixed (`Cooldowns.lua:327`, `434`). *verified*
- **[ux]** "Text size" doesn't change the settings window itself. *verified*
- **[ux]** The campfire glow keeps its old height after the frame is resized. *verified*
- **[idea]** Delete profile asks you to type a name; a list would be safer.

## 5. Per part

| Part | State |
|---|---|
| Core | Sound base. Weak spots: exports and migrations (1). A retired frame may need a reload to come back, by design. |
| Unit frames | Heal prediction, campfire glow, role and ready check marks untested. |
| Raid frames | No bugs found. Hooks Blizzard's compact frames, so a patch can break it. |
| Nameplates | Falls back to Blizzard's plates on an error. |
| Class panel | Refreshes too often. Swing timer is a best guess without a combat log. |
| Cast bar | Only the slot height (4). |
| Action bars | Shared backups, slot-change cost. |
| Combat text / log | Icons on hits are worked out from timing. |
| Loot | No bugs left that I know of. A failing roll card hands the roll back to Blizzard. Real group rolls and master loot untested. |
| Minimap | Disc and clock logic is the most fragile part of the addon. |
| Chat | Window matching by name (1). Depends on Blizzard's dock internals. |
| Tooltips | No bugs left that I know of. |
| Quest tracker | Walks Blizzard's internals, so a patch can break it. |
| XP bar | Fine. |
| Buffs | Fine, apart from the possible cost above. |
| Highlighter | No bugs found. English names; only the soft target lights up (client limit). |
| Weapons & consumables | Shift rescan. |
| Character | Fine. English labels. |
| Level-up banner | Untested at a real level-up. |
| Meter | Finds the meter by guessing from global names; `/ox meter Name` overrides. |
| Integrations | Silent Baganator failures. |
| Bug grabber | Works. |
| Settings window | Text size, profile deletion (4). |

## 6. Suggested order

1. Class panel, action bar and Shift-press costs.
2. Before sharing: README, mentions of Claude, chat window matching, exports.
