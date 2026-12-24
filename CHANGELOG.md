# Changelog

## Unreleased

- Waypoint, a new part: a pillar of light stands where the quest you follow wants you, with its name and distance, in place of the game's small icon. Click a quest in the tracker, or start tracking it in the quest log, to follow it. Click it again to stop. Where the game has no position for a quest, the map pin is put there, and your own pin comes back afterwards. Out of view, a gem at the edge of the screen points the way. Map pins and your corpse work too.
- Unit tooltips: names in class or reaction color, the level in its difficulty color, a colored Elite, Rare or Boss mark, a dimmer guild, "Targeting: X" (red when it is you) and health in numbers on the bar, which is a little taller for it.
- Item tooltips: the frame takes the item's quality color (uncommon and better), the icon stands beside the name, and how many you have and the vendor price are added, unless Syndicator, Auctionator, TradeSkillMaster or the game already shows them.
- Tooltips: "Position" is a fixed spot, moved with Move frames, or at the mouse. "Hide unit tooltips in combat" is new, off by default.
- With Leatrix Plus's "Enhance tooltip" on, OxUI leaves unit tooltips and their position to it.
- Loot rolls: "Hide after" puts a roll card away once you pass, greed or pass, or make any choice, instead of keeping it until everyone has chosen. Never by default.
- Class panel: "Reminders" in the Cooldowns settings: the stance or aura, blessing and self-buffs of the top row, to reorder or hide. Drop more of your own buffs there from the spell book; they glow while missing.
- Target frame: the cast bar sits above the frame, no longer over the class panel, and stays put when debuffs come and go.
- Hidden Blizzard frames that the game moves during combat are put away again when it ends, instead of in the middle of it.
- Quest tracker: timed quests get a stopwatch and a bar that runs out, in place of the Quest Timers window. The quest and its objectives are on hover. It sits under the minimap and moves with Move frames.
- XP bar: its tooltip shows this session: time, experience gained, levels, experience per hour and time to the next level. A reload doesn't reset it.
- Consumables: food stops pulsing once you are Well Fed. Some foods were taken for an elixir and kept pulsing.
- Consumables: the time left shows on the icon, for elixirs, food, poisons, oils and stones. "Time left on consumables" turns it off.
- Class panel: long cooldowns are the larger icons now (32 px), short ones smaller (25 px). Sizes you set yourself stay.
- Combat text: "Hide damage you deal under" and "Hide damage you take under" keep small hits off the screen.
- Combat text: abilities no longer show the plain melee icon when the hit comes a little late, and poison hits show the poison on your weapon.
- Combo points have their own settings page: shape (diamonds, orbs, blood drops, squares, bars), color, size, spacing, with or without empty points, in the class panel or anywhere you like. The ones on nameplates follow.
- Combo points moved from the player frame to the class panel, right above the main bar (Slice and Dice).
- Consumables start on top of the player frame, unless you moved them.
- Rogues: the poisons in your bags show on the consumables bar by themselves, the best rank of each kind. Left-click one for the main hand, right-click for the off hand. They glow when a weapon is bare only if you right-click them in the Consumables box.
- Nameplates: your combo points show under your target's health bar, for rogues and druids in cat form. "Combo points on your target" turns them off.
- Nameplates and target frame: casts you can't interrupt are grey with a shield, also when the game hides that from addons; they could look interruptible before. An interrupted cast turns red for a moment and says who did it.
- Micro menu: no more Blizzard_MicroMenu errors when one of its buttons hides, and a button that appears later takes its place in the row.
- Class panel: a cooldown that gives you a buff (Blade Flurry, Evasion, a trinket) counts down the buff in amber while it lasts, then the cooldown. "Buff time, then cooldown" in the Cooldowns settings turns it off.

## 0.4.0

- Names in Cyrillic, Korean and Chinese letters show properly on unit, party and raid frames, nameplates and loot rolls, instead of boxes.
- Unit frames: the raid mark on your target also shows when the game hides its number from addons. It is a little larger and sits above the frame's border.
- Class panel: pick your spells per character. In the Cooldowns settings, click a spell to hide or show it, drag it to change the order or the row, drag it out of the window to remove it, or drop one in from the spell book. "Reset spells" brings everything back. This replaces the slider for the number of icons.
- Class panel: a bar of consumables. Drop elixirs, food, poisons, oils or stones from your bags into the Consumables box; click them to use them, in combat too. The bar starts under the player frame, or where the weapon button was, and moves with Move frames. One glows while its buff, or anything on your weapon, is missing. Right-click an item in the box to choose: glow when missing (amber corner), or only when needed.
- Removed the Weapons & consumables button, `/ox poisons` and `/envenom`: the consumables bar replaces them. Its "Swap hands" setting carries over. Crafting poisons by Shift-click is gone.
- `/ox` opens the settings, and the commands they already cover are gone, with the test and debug ones. Left: `/ox chat toggle | hide | show` for macros and `/ox meter FrameName`.
- Class panel: trinkets you can use, your racial, healthstone and best healing and mana potion show in the long row when you have them. Any other item can be dropped in from the bags.
- Class panel: Preview button, a ten-second made-up fight.
- Class panel: "Opacity out of combat" goes from always visible to hidden, in place of the "Faded out of combat" switch.
- Class panel: long cooldowns (defensives, burst) have their own smaller row, so they are no longer cut off after the tenth spell. Their size is a slider.
- Class panel: an icon flashes once when its cooldown is over. Switch: Cooldowns, "Flash when a cooldown is ready".
- Class panel: Overpower, Revenge, Riposte, Counterattack, Mongoose Bite and Hammer of Wrath get an amber edge while they can be used.
- Class panel: icons turn red when your target is out of range. Spells you can't use right now are dark but keep their color, spells on cooldown are grey.
- Class panel: cooldown icons have tooltips, and the attack timer under the main bar shows its seconds.
- Class panel: rows wrap when they are wider than the panel, the gap above the cast bar is smaller, and no room is kept for a cast bar that is off.

## 0.3.0

- New flat theme: Neon.
- The Modules page has two columns.
- "Text size" also scales the settings window.
- A new profile is in use right away, without a reload. Picking another profile asks, then reloads the UI for you.
- Delete profile is a list to pick from and asks before deleting, instead of a name to type.
- The campfire glow follows the size of the portrait.
- Baganator: empty slots no longer keep the color of the item that was there, and edges no longer color the slots next to them. Only uncommon and better items get a colored edge.
- Chat: a window of your own called Guild, Group, Whispers, Logs, Meter or Errors is left alone. A tab of OxUI's you close stays closed; "Rebuild chat tabs" brings it back (Meter and Errors after a reload).
- Edit Mode backups of a character's own layout are kept per character.
- Exported settings leave out where this computer's action bars are. Importing skips values that don't fit, and older strings and stored profiles are brought up to date.
- A cast bar taller than 16 px makes the class panel taller instead of spilling out of it.
- `/ox toggle luaerrors` works.
- The Errors tab shows where a blocked action came from.
- Problems skinning Baganator show in `/ox errors`.
- Upcoming: spells that need a talent you no longer have aren't listed.
- Less work on zone changes, after loading screens and when the game blocks aura reads.
- Less work in combat: the class panel refreshes at most once per frame, a changed action slot restyles only its own button, and the weapon button ignores Shift while its list is closed.
- Minimap: an ox icon left of the zone name opens the OxUI settings. Switch: Minimap, "OxUI menu icon next to the zone name".
- New part, Upcoming: a tab in the spell book (P) with the new spells and higher ranks ahead of you, by level, with prices. Its settings page picks what to show and can announce new spells in chat when you level up.
- The level-up banner shows the spells you can train at the new level and their price. Switch: Upcoming, "Spells on the level-up banner".
- The unit frames preview shows a few buffs and debuffs on the party frames.
- Unit frames show players' first and last names. Switch: Unit frames, "Players' full names".
- A class panel you have moved stays put when its top row appears or empties.
- Cast bar and weapon button sizes changed in combat are applied, the button's once combat ends.
- Nameplates: "Your debuffs shown" at none clears plates already on screen, and large names no longer run into the debuffs.
- Minimap: addon buttons with a moon or calendar icon are no longer taken for the day/night disc.
- The day/night disc is always hidden with the minimap part on; its switch is gone.
- Hide anything has a switch for other addons' coordinates.
- Removed `/ox hide`, `/ox unhide` and the Show hidden frames button. The Hide anything page stays.
- New profiles show in the profile list right away.
- Flat themes also color the tooltip health bar, quest tracker text, combo points and level-up number.
- Leveling up in cat or bear form names the mana gain correctly.
- OxUI no longer turns red error messages back on when another addon silenced them.
- With the chat part off, the bug grabber's Errors tab leaves your chat's look alone.
- Friendly NPCs all get the same OxUI name, with their title ("Paladin Trainer"), instead of only the one you face. Switch: Nameplates, "All friendly NPCs".
- The highlighter also marks chests, footlockers and strongboxes.
- Combat text shows misses, yours and theirs.
- Questie's quest icon on nameplates lines up with the health bar.
- Role icons on party frames are clearer; their size is a slider.
- Raid frames have their own settings page: name size, health bar style and a preview.
- Quest tracker: sharp level gems, and a slider for the objective text size, and long quest titles no longer push into the next quest.
- Tooltips, the quest tracker, the minimap, the XP bar and buffs have a Preview button.
- The consumables button always shows the same icon, not the first item in its list.
- Roll cards are smaller: one line sums up the roll, and the table of who rolled what opens beside the card on hover, and for 5 seconds when a roll of yours is decided. To keep the full list in the card: Loot, "Table of rolls", "Inside the card".
- Combat starting while frames are unlocked ends their previews: no more empty frames left up or a cast bar stuck on its sample.
- Party debuffs show in combat (without the dispel colors, which the client hides then).
- Restore Edit Mode says so when there is no saved copy, and forgets the bar positions OxUI had kept.
- OxUI's combat log filter no longer causes an error in the chat settings. It's an option now (Combat text), and your own filter comes back when it's off.
- Combat text: Retribution Aura, Thorns and Fire Shield damage has its own icon.

## 0.2.0

- New part, Loot: a loot window, a feed of what you looted and what it's worth, and roll cards with everyone's choice and number. `/ox loot test` shows all three without a group.
- Every fine-tuning slider applies at once, no reload.
- Combat text: like hits close together merge into one line ("-312 x3"); the window is a slider.
- Weapons & consumables: elixirs already on you are greyed; the food row hides in combat.
- Party frames: role badges, your buffs on each member, ready check marks.
- Preview buttons for the cast bar, unit frames, nameplates and highlighter.
- The highlighter also marks quest objects you still need.
- Your portrait shows up at login.
- Party and target frames are filled in after a reload.
- The quest tracker starts folded; open it and it stays open for that character.
- Hidden frames that no longer exist after a game patch are forgotten, with a note in chat.

## 0.1.0

First release.

- Six styles: Forged iron, Gold, Tokyo Night, Nord, One Dark Pro and Black'n'White.
- Player, target, target of target and pet frames, with heal prediction and a campfire glow on your portrait.
- Party frames of OxUI's own; Blizzard's raid frames restyled in place.
- Class panel for every class: self-buffs with reminders, one main bar, learned cooldowns, and the cast bar.
- Restyled action bars, minimap, chat, tooltips, quest tracker, XP bar, buffs and level-up banner.
- Move mode for every part: snap grid, Shift for free placement, right-click a handle to reset it.
- Hide anything page, plus `/ox hide` and `/ox what` for things under the mouse.
- Enchant labels on the character sheet; poison button for rogues.
- Pointy and Baganator restyled to match.
- Settings window: `/ox`, or the addon compartment.
