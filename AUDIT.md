# OxUI audit — 2026-12-22

Scope: all 27 Lua files (`Upcoming.lua` and `UpcomingData.lua` added in a second pass the same day), the toc, `build.sh`, README, changelog, and the saved variables in `WTF`. Replaces the audit of 2026-12-21; its notes that still hold are kept.
Method: read every file; syntax check (all compile); bytecode scan for stray globals (none, only intended ones are set); read `OxUIDB.errors` and Blizzard's saved combat log filters. **Nothing here was run in-game**.
Fixed since the first pass and removed below: chat window matching, Edit Mode backup keys, exports, imports and migrations, class panel, action bar and Shift costs, cast bar height, silent Baganator errors, `luaerrors`, README. They still need a look in-game (6).

Tags: **[bug]** wrong behavior found in the code · **[risk]** works, but can hurt the player's setup · **[perf]** cost
for little gain · **[health]** code quality · **[ux]** settings and feel · **[idea]** improvement.
Confidence: *verified* = read in the code or in saved data; *suspected* = depends on how this client behaves.

---

## 1. Risks to the player's setup

- **[risk]** Taint candidates to watch for ("action blocked" messages): `ApplySystemAnchor` called on mover reset, tracker heights set on Blizzard's frames, hiding the pet and possess bars. *suspected*
- **[risk]** English-only matching: herbs, veins, chests, class spells, "well fed", "Speed", enchant labels, "Blessing of". Loot is the exception and reads the client's own format strings. Only matters before sharing. *verified*

## 2. Performance

Nothing here was measured; ordered by how often it runs.

- **[perf]** Minimap: the day/night search walks the whole map tree on every zone change; heavier with many Questie or gathering pins (`Minimap.lua:94`). *verified*
- **[perf]** When aura reads are blocked, `A.UnitAuras` tries every way again on each event. *verified*
- **[perf]** Buffs: a new closure and `pcall` per duration update (`showExact`). How often it runs is *suspected*.
- **[perf]** Meter: scans all globals twice after each loading screen while no meter is found (`Meter.lua:16`). *verified*

## 3. Code health and release

- **[health]** Leftovers: `Interface/AmberUI-backup`, `AmberUI.lua(.bak)` in `WTF`, and the Envenom import in `Poisons.lua`, which can go once the Envenom addon does. *verified*
- **[health]** Rule that still holds: never read `A.Tune` at file load.

## 4. Settings and feel

- **[ux]** "Text size" doesn't change the settings window itself. *verified*
- **[ux]** The campfire glow keeps its old height after the frame is resized. *verified*
- **[idea]** Delete profile asks you to type a name; a list would be safer.

## 5. Per part

| Part | State |
|---|---|
| Core | Sound base. A retired frame may need a reload to come back, by design. |
| Unit frames | Heal prediction, campfire glow, role and ready check marks untested. |
| Raid frames | No bugs found. Hooks Blizzard's compact frames, so a patch can break it. |
| Nameplates | Falls back to Blizzard's plates on an error. |
| Class panel | Swing timer is a best guess without a combat log. |
| Cast bar | No bugs left that I know of. |
| Action bars | No bugs left that I know of. |
| Combat text / log | Icons on hits are worked out from timing. |
| Loot | No bugs left that I know of. A failing roll card hands the roll back to Blizzard. Real group rolls and master loot untested. |
| Minimap | Disc and clock logic is the most fragile part of the addon. |
| Chat | Depends on Blizzard's dock internals. |
| Tooltips | No bugs left that I know of. |
| Quest tracker | Walks Blizzard's internals, so a patch can break it. |
| XP bar | Fine. |
| Buffs | Fine, apart from the possible cost above. |
| Highlighter | No bugs found. English names; only the soft target lights up (client limit). |
| Weapons & consumables | Fine. English "well fed". |
| Character | Fine. English labels. |
| Upcoming | New. The bundled list is well formed (1,356 entries, no duplicates), but its levels and prices weren't checked against trainers. Depends on the spell book's internals; it narrows Blizzard's search box. |
| Level-up banner | Untested at a real level-up. |
| Meter | Finds the meter by guessing from global names; `/ox meter Name` overrides. |
| Integrations | Errors go to `/ox errors`. Baganator slot colors follow its border texture. |
| Bug grabber | Works. |
| Settings window | Text size, profile deletion (4). |

## 6. Next

1. Check in-game: Baganator slot colors after moving items; closing the Logs tab, then a reload; "Rebuild chat tabs"; cast bar height at 30 in the forged iron style; class panel cooldowns in combat; Shift with the weapon list open and closed; export and import.
2. Only testable in play: group rolls and master loot, a real level-up, heal prediction, role and ready check marks, "action blocked" messages.
3. The rest of 2 (minimap search, blocked aura reads, meter scan), then 4.
