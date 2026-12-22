# OxUI audit — 2026-12-21

Scope: the 22 Lua files of the time (~11,300 lines; `CombatLog.lua`, `ErrorChat.lua` and `ClassData.lua` came later), the settings window, saved variables in `WTF`, and the last stored Lua error.
Method: bytecode scans for stray globals and polling, then reading the risky paths. Nothing here was run in-game.

Tags: **[bug]** wrong behavior found in the code · **[risk]** works, but can hurt the player's setup · **[perf]** cost
for little gain · **[health]** code quality · **[ux]** settings and feel · **[idea]** improvement.
Confidence: *verified* = read in the code; *suspected* = depends on how this client behaves.

---

## 1. Behavior on this client

- **[risk]** English-only matching all over: herb names, `" Vein$"`, `"^Seal of"`, `"well fed"`, `"Speed X.XX"`, reactive spell names, campfire names, enchant labels. A non-English client breaks silently. Only matters before sharing OxUI. *verified*

## 2. Code health

- **[health]** Fine-tuning reads `A.Tune` when a part is enabled or built. Rule: never read it at file load (checked: no file does now).
- **[health]** `Interface/AmberUI-backup` and the `AmberUI.lua(.bak)` files in `WTF` are no longer needed; delete when you like.
- **[health]** `Poisons.lua` still has its Envenom import (takes over `EnvenomDB` once, hides `EnvenomBar`). Envenom is still installed (disabled); drop the import once it's gone.
- **[health]** Two one-time actions keep their own flags on purpose, since they depend on the game and not on saved data: `barsAligned` (first Line up after Edit Mode loads) and `poisons.migrated` (the Envenom import).

## 3. Settings window and UX

- **[ux]** ~~Reload-only fine-tuning~~ done 2026-12-21: every slider applies live. A `live` that fails or returns `false` falls back to "reload needed" (`A.ApplyTune`).
- **[ux]** Protected frames can't come back from Hide anything while in combat (by design of the game).

## 4. Per part

| Part | Notes |
|---|---|
| Core | `A.Retire` hooks `SetParent` for good, so a retired frame can't come back without a reload (by design). `A.HideUnderMouse` stores paths; ones that stop resolving are dropped after 3 logins (10 if nothing of the path exists), with a chat note. |
| Unit frames | Values are secret on this client: health text falls back to `AbbreviateNumbers` and power hides for rage/energy NPCs. Heal prediction, campfire glow, PvP badge and party frames are untested. Party frames: role badge, your own buffs (top-right of health), ready check marks (untested). Party debuffs read auras directly, so in combat they may fall back to only yours. |
| Raid frames | Restyles Blizzard's compact frames through hooks: cheap, but each Blizzard patch can change the hook names. No fine-tuning (sizes belong to Edit Mode). |
| Nameplates | Friendly plates are left to Blizzard, so friendly and enemy plates look different. |
| Highlighter | Only the soft-target node lights up (client limit). |
| Action bars | *Line up bars* is deterministic now; keep it that way (no inverse transforms). |
| Cast bar | "X - No Text" spell names are patched; target cast timing depends on `UnitCastingDuration` existing. |
| Cooldowns | Class data lives in `ClassData.lua` (`A.CLASS`). Swing-timer quality depends on `UNIT_COMBAT`. In-combat cooldowns use duration objects (untested). |
| Combat text | `DAMAGE_TEXT_FONT` needs a relog (noted in its tooltip). Like plain hits within the merge window (default 0.5 s) become one line, "-312 x3"; crits, partials and hidden amounts never merge. |
| Chat | Tabs depend on `FCFDock` internals (`pinDock` hooks); fragile across patches. |
| Minimap | The day/night disc took several attempts to hide (art matching); `/ox what` is the tool for it. The drawer defers to HidingBar. |
| Quest tracker | Restyle by walking Blizzard's internals; Questie colour codes handled. The fold is remembered per character. |
| XP bar | Fine. |
| Buffs | Only font sizes are tunable; icon size is Edit Mode's. |
| Loot | Blizzard's LootFrame runs unseen underneath; rolls read from C_LootHistory, else from chat lines. Real group rolls and master loot untested; `/ox loot log` keeps the events. |
| Level-up banner | Attribute gains measured by diffing base stats; untested at an actual level-up. |
| Weapons & consumables | Active elixirs are greyed ("Already active" in the tooltip). The food row hides in combat and the list shrinks (secure state snippet on the list). |
| Integrations | Baganator applies only on its "Blizzard" skin; Pointy hooks a global. |
| Character | Enchant labels from `C_TooltipInfo`; English matching. |
| Meter | Finds the damage meter by scanning `_G` names: a guess (`/ox meter Name` overrides). |
| Options | Searchable, sorted, pinned pages. |

## 5. Suggested order

1. A play session against a test checklist: combat text (merging), weapon button (elixir grey, food row in combat), every fine-tuning slider, party frames (roles, buffs, ready check), nameplates, Restore Edit Mode, combat log filter, Errors tab.
2. Test profiles with a second character.
