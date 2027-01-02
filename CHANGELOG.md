# Changelog

## 0.27.0

New

- Map tab: the bosses are marked on the dungeon maps. Point at a skull for the name. The places come from the DungeonJournal addon by Exehn. "Bosses" in the chat settings turns them off.

## 0.26.0

New

- Map tab: maps of the dungeons, floor by floor, with arrows to turn them. They come from the DungeonJournal addon by Exehn; those of the new dungeons are by Santiago Reyes. "Dungeon maps" in the chat settings turns them off.
- Map tab: the five places where the Crest of Lordaeron can be are marked in the Ruins of Lordaeron. Point at one to see where to look.
- Combat text: the experience you gain, in the incoming lane. "Experience" in its settings turns it off.

Changed

- The breath bar is filled with moving water in every look (grey in Black'n'White), instead of the look's own timer color. "Breath" on the Bar textures page picks another texture.
- Nameplates: your debuffs are bigger, and their time is smaller and in the corner, so you can see the icon. "Debuff timer size" is a new setting next to "Debuff icon size".

## 0.25.0

New

- Chat: the Whispers tab lights up and pulses when a new whisper arrives, until you open it.
- Bar textures: a page of its own to pick the texture of each bar (health, mana, rage, energy, focus, cast bars, class panel, target debuffs, XP, timers). Until you pick one, a bar has the look's own, and what you pick stays when you change the look.
- Every look starts with Warcamp's bars, with mana, rage and each kind of debuff in its own colors. Black'n'White keeps them grey.
- The liquids in the bars move. "Moving liquid in bars" turns it off. On nameplates only your target's moves; "On nameplates" makes it all of them, or none.

Changed

- Target debuffs: bars of one kind stay together in every look, as they did in Warcamp.

## 0.24.0

Changed

- Warcamp is the look OxUI starts with. If you already use OxUI, yours stays as it is.
- Lighter on memory: the class panel, the procs and the Map tab make far less throwaway data, and Edit Mode's layouts aren't read again after every fight.

Fixed

- Chat: with many tabs, the row of tabs was laid out again on every frame.

## 0.23.0

New

- Chat: a Map tab with the zone map, your group, flight masters, your body and your map pin. It follows you; the wheel zooms, dragging looks around, right-click goes back to you. Shift-M opens and closes it. It can show the terrain with place names instead of the drawn map (button in its corner), and Questie's icons: quests, and the trainers, bankers and the like ticked in its map menu. The zoom it opens with and following you can be set. "Map tab" on the Modules page turns it off, and "Unexplored areas" on the Chat page shows the places you haven't been to, tinted or in full.
- Unit frames: "Your name on your own frame" can be switched off.
- Procs: "Sound for procs" is a choice: a slash, a heartbeat, a war drum or an anvil made for OxUI, the alarm, Hammer of Justice, Clearcasting, or none. Picking one plays it.

Changed

- Warcamp: its art is redrawn, sharp at any size.
  - Borders are one flat iron strap with a riveted plate on each corner. The thorns and horns are gone.
  - The horned helm on top of windows is gone.
  - Health is wet blood, rage is molten, mana is rippling water.
  - Cast bars burn through a row of war glyphs.
  - Debuffs on your target are filled by what they are: blood for bleeds, bubbling poison, fire, ice, shadow, holy light, arcane, or cracked iron for blows and shouts. Debuffs of a kind stay together, in the order of their box.
  - Chat and windows have a leather background that isn't stretched.

Fixed

- Procs: Revenge and other skills that work on any enemy burn after your block, dodge or parry whatever you target. Overpower burns only on the enemy that dodged.

## 0.22.0

New

- Class panel: procs burn above the panel, big, with a sound. They are picked in the new Procs box of its settings:
  - Every class's buff procs are built in, Clearcasting, Shadow Trance, Missile Barrage or Maelstrom Weapon among them. Click one to turn it on or off.
  - Skills are dropped in from the spell book. Strikes like Overpower, Revenge, Riposte, Mongoose Bite or Execute burn while you can use them, those with a cooldown when they are ready.
  - "Sound for procs" switches the sound off, and Move frames moves them.

Changed

- Class panel: "Debuffs above the target frame" is gone. What is in the debuffs box of the settings is shown; an empty box shows none.

## 0.21.0

New

- Class panel: a warrior's main bar is rage, with the attack timer under it. It burns at 90% rage or more; "Flames at 90% rage" switches that off.
- Target and focus: your own debuffs show their time left.

Changed

- Class panel: Battle Shout and shaman weapon imbues are icons in the top row, next to the other buffs. They glow while missing.
- Class panel: a shaman's main bar is the attack timer.
- Class panel: your debuffs above the target frame are always bars. The icons-only look is gone.
- Class panel: these bars sit higher by default, right of your character and clear of the target and focus frames.
- Combat text: a hit that could be someone else's is not shown, rather than guessed.

Fixed

- Combat text: your white hits show again, killing blows too. The game reports a swing's hit about half a second after its combat log line, and OxUI took it for someone else's.
- Breath bar: out of the water, the time no longer climbs past your full breath.

## 0.20.0

New

- Minimap: hover the zone name to see the biomes you are in. A zone can be several at once.

## 0.19.0

New

- Target and focus: on enemies, everyone's debuffs and the enemy's buffs, not just your own debuffs. Yours come first and larger; magic buffs, which can be purged, have a blue edge.
- Target and focus: on friends, debuffs too, before the buffs and in the color of their type.
- Unit frames: a switch for each of these, and the number of auras counts each kind by itself.
- Bug grabber: a broom in the top right corner of the Errors tab clears the errors.
- Bag buttons, when shown, match the action bars: square icons with a thin edge, faded empty slots and a plain count of free slots.

Fixed

- Bag buttons no longer come back scattered when you untick "Hide bag buttons".

## 0.18.1

Fixed

- Chat: Enter, / or a reply brings hidden chat back again, ready to type.
- Pet frame: hunters see their pet's happiness again, right of the frame. Hover it for damage, loyalty and diet.
- Party frames: debuffs have their dispel type's color again, now in combat too.
- Class panel: a new seal no longer starts with the previous one's duration, and Slice and Dice goes by the combo points you spend.
- Minimap: hiding the micro menu no longer leaves an empty strip; the frame closes up under the clock.
- Minimap: with the Minimap part off, other addons' buttons follow Blizzard's round map again.

## 0.18.0

New

- Nameplates, target and focus: cast bars show the seconds left on the right.
- Loot feed: flames on good loot. Rare items flare up briefly, epics burn higher with embers, legendaries burn as long as they show, and quest items get fire on the icon. "Flames on good loot" switches it off.

Fixed

- Buffs: in combat, long buffs could switch from exact minutes to rounded hours ("2 h" instead of "91m").
- Combat text: Shadow Word: Pain and other damage over time often showed a generic icon, such as Shadow Bolt: on several enemies, after a recast, or when a talent makes it last longer. Channeled spells and spells that hit several enemies did too. They get their own icon now, and a spell that can't be told gets none.

## 0.17.0

New

- Class panel: right-click a spell in the Reminders box to turn its glow on or off, as for consumables. The seal, Battle Shout or weapon imbue of the main bar is in that box too: right-click it for the red pulse in combat.
- Class panel: right-click works on everything in the Consumables box now. Potions and healthstones glow while they are ready to use, in and out of combat. Off until you right-click them.
- Raid frames: "Players' full names". Off shows just the first name.
- Raid frames: width and height, saved in your Edit Mode layout.
- Raid frames: show or hide buffs and debuffs.

Removed

- Class panel: the "Pulse on missing buffs" switch. If you had it off, everything on your list stays without a glow.
- Class panel: the "Buff time, then cooldown" switch. The icons always show the time of your buffs and shields now.
- Class panel: the "Flash when a cooldown is ready" switch. Icons always flash when their cooldown ends.
- General: "Blood health bars". Health on unit frames is always crimson, with the reaction color in a strip on top. Nameplates are colored by reaction.
- General: "Frame ornaments". Horns, chains and crests are part of the looks that have them.
- Class panel: "Swap hands". On weapon consumables, left-click is the main hand and right-click the off hand.
- Upcoming: "Total price per level". "Prices" covers the totals too.
- Chat: "Tab width".
- Chat: "Hide chat" in the settings, and `/ox chat`. The button in the bottom left corner does it.
- `/ox meter`. `/ox` just opens the settings now.
- XP bar: "Reputation strip height". Experience and reputation share the bar evenly.
- Hide anything: "Action bar background art".
- Raid frames: "Health bar". The look decides, as on the unit frames.
- Minimap: pinning the addon drawer open, in the settings and by clicking its arrow. It opens while you hover.

Changed

- Settings: what hides parts of the minimap moved from Hide anything to the Minimap page.
- Settings: the drawings in quest and NPC windows are a part of their own, "Window drawings" on the Modules page.
- Settings: the damage meter's chat tab is switched on the Modules page only, no longer on Chat too.
- Nameplates: the whole health bar shows whether a mob is hostile (red), neutral (yellow) or friendly (green), or a player's class color. It was a thin strip on top of a red bar.
- Clearer names in the settings:
  - Action bars: "Button size", "Undo OxUI's bar layout" (was "Restore Edit Mode"), "Gap to the side bars".
  - Nameplates: "Fade other plates", "Target plate size".
  - Combat text: "Where your hits show", "Combine repeated hits within".
  - Waypoint: "Hide marker within".
  - Quest tracker: "Quest diamond size".

Fixed

- Settings: the question before an import opened behind the import window. It now opens on top, in the middle of it.
- Nameplates: with friendly units on "Full plate", mailboxes and other objects got a health bar. They show just their name now.
- Quest tracker: the level on the followed quest's diamond was hard to read. It's white with a dark outline now. The numbers on all diamonds sit in the middle.
- Combat text: "Hide damage under" did nothing for amounts the game hides, as it often does in combat. Those are filtered too now, incoming and outgoing. Misses and full absorbs still show.
- Nameplates: "All friendly NPCs" and "Friendly name size" grey out unless friendly units are on "Name only".

## 0.16.0

New

- Combat text: "Hide heals under", next to Heals under Incoming. Hides heals on you smaller than the number you pick.

Fixed

- Quest tracker: the diamond of a quest that Waypoint shows with a map pin went dark, as if it wasn't followed, and a second click started it over. It stays lit now, and a second click stops it.

## 0.15.0

New

- Combat text: your hits can show over the nameplate of the enemy you hit, right of you as before, or both ("Show them" under Outgoing). Enemies without a nameplate keep theirs right of you. Height and rise are under Adjustments.
- Class panel: shields on you show their time left above the icon, and a white bar on it for how much they can still absorb. The cooldown stays visible. Power Word: Shield, Ice Barrier, Mana Shield, Fire, Frost and Shadow Ward, Templar's Bulwark, and spellstones. Part of "Buff time, then cooldown".
- Class panel: for priests, mages and warlocks, a shield on you takes the main bar: how much it can still absorb, and its time left. The spirit regen timer shows as a strip under it meanwhile. "Shield on the main bar" switches it off.
- Class panel: Templar's Bulwark is among the paladin's long cooldowns.

Fixed

- Combat text: a hit your shield soaked up completely showed "-0 (absorbed)". The zero is gone.

Removed

- Combat text: the "Others' hits on your target" option. Only your hits, and your pet's, show.

## 0.14.2

Fixed

- Action bars: a slot you dragged a spell out of stayed lit, as if something was still in it.
- Action bars: casting several spells in a row could make every button flash as if its cooldown had ended. Only the spell whose own cooldown ended flashes now. The class panel's icons follow the same rule.

## 0.14.1

Fixed

- Combat text: Death Mark's damage showed the white-hit icon. It now shows its own, and when two of your damage-over-time effects tick close together, each hit gets the icon of the one it fits best.

## 0.14.0

New

- Class panel: your debuffs on the target show on top of the target frame while they are on, in the order you applied them. As icons, or as icons with a bar like Slice and Dice's. Drop the ones you want into the new "Debuffs on your target" box of the Class panel settings, from your spell book, or a poison from your bags. Move frames moves them.

## 0.13.1

Fixed

- The quest timer under the minimap overlapped the quest tracker's header when the gap between them was small. It now sits in the middle of that gap, a little smaller if it has to, and clear of the minimap frame's spikes.
- Quick menu: muted sound was easy to miss. The button now turns red with a crossed-out speaker, and the menu's mute row lights up.
- Combat text showed other people's hits on your target. It now shows yours and your pet's only; "Others' hits on your target" is off until you tick it.

## 0.13.0

New

- **Third War**, a look after the Warcraft III interface, with its own art: castle stone and twisted gold frames with set gems, hanging from iron chains, blue brocade titles with gold lettering, a rune circle carved in slate behind the content, a purple experience bar and a gem-set keystone with gold scrolls on the windows. "Frame ornaments" turns the chains, spikes and keystone off.

## 0.12.0

New

- **Shinobi**, a ninja look with its own art: black lacquer rods lashed with red cord, kunai and tassels on the corners, scorched paper titles with dark ink, a moonlit ink wash behind the content and a porcelain fox mask with nine tails of fire on the windows. "Frame ornaments" turns the kunai, tassels and mask off.

## 0.11.0

New

- **Void**, a look with its own art: frames of floating obsidian shards with violet light in the cracks, a dark nebula behind the content, crystal-ended bars and a black sun on the windows. "Frame ornaments" turns the loose shards and the black sun off.

## 0.10.0

New

- **Dead Channel**, a cyberpunk look with its own art: red HUD frames with cut corners, yellow and cyan markings, a neon grid under a dark skyline, neon-lined bars with circuit ends, a mono font and a glitching ox hologram on the windows.

Changed

- "Horns and crests" is now "Frame ornaments" and covers Dead Channel's markings and hologram too.

Fixed

- The PvP badge was half hidden under the frame in Warcamp and Warband. It now sits on the frame's corner, in place of the ornament there.

## 0.9.0

New

- **Warcamp**, a new look with its own art: blackened steel frames with bladed corners, horns and spikes, dark war cloth for titles, charred hide panels, spiked bars and a horned helm on the windows. Pick it under General > Look.
- **Warband**, its brighter and rougher sibling: riveted iron, ivory horns, red war cloth, scarred leather and a horned skull.
- "Horns and crests" turns the horns, spikes, helms and skulls of both looks off.

## 0.8.0

New

- Blizzard's quest, gossip, vendor, mail and trainer windows in the OxUI look, with a line drawing in the corner. Each, and the drawings, can be switched off on the Integrations page.

## 0.7.0

New

- Blizzard's popups and the Esc menu in the OxUI look. Each can be switched off on the Integrations page.

Fixed

- OxUI's button in the Esc menu no longer interferes with Blizzard's own (Log Out, Exit Game, Edit Mode).
- Sizing, lining up or moving the action bars no longer causes blocked bars in combat and cooldown errors. OxUI asks for a reload afterwards, before you open Edit Mode.

## 0.6.0

New

- Quick menu: hover a small button for volumes, mute, auto loot, nameplates, camera distance and reload. Click it to mute. Pick the rows in the settings.
- Character sheet: item level and durability on each slot, and a "No enchant" mark where one is missing (at max level, at any level or never).
- Focus frame: the unit you set with /focus, with its cast bar and your debuffs (or its buffs, on a friend).

## 0.5.1

New

- Nameplates show threat in a group or with a pet: a glow around the health bar before you pull a mob (or, as the tank, before you lose it), and your threat in percent.

## 0.5.0

New

- Waypoint: a pillar of light at the quest you follow, a map pin or your corpse, with its name and distance. Click a quest in the tracker to follow it.
- Combo points have their own page: shape, color, size and place. They start in the class panel and also show on your target's nameplate.
- Timers: breath, fatigue and Feign Death bars look like the cast bar and share its size. Timed quests get a stopwatch and a bar, in place of the Quest Timers window. Each can be switched off and moved.
- Quest tracker: the level diamond is now the button to follow a quest, in place of Blizzard's round one on top of it. It fills in while you follow the quest and shows a "?" when it is ready to hand in.
- Unit tooltips show class or reaction colors, level difficulty, elite and rare marks, the unit's target and health in numbers.
- Item tooltips show the icon, the quality color, how many you have and the vendor price.
- Tooltips can sit at the mouse, and unit tooltips can hide in combat.
- XP bar: the tooltip shows this session's time, experience per hour and time to level.
- Consumables show their time left. Rogue poisons in your bags show up by themselves.
- Consumables: poisons and stones or oils count apart. Each glows until both weapons have one.
- Class panel: reminders can be reordered, hidden or added. A cooldown that gives a buff counts down the buff first.
- Combat text can hide small hits.
- Action bars can show macro names (off by default).
- Chat: the friends, channels and chat menu buttons can be hidden one by one, on the Chat page (they were one switch in Hide anything).
- Loot rolls: "Hide after" puts a roll card away once you have chosen.

Settings window

- Scroll bars on the page list and on long pages.
- The window hides while you move frames and comes back when you lock them.
- "Reset all", "Reset spells", "Reset adjustments" and importing settings ask first.
- Adjustments (was "Fine-tuning") fold away on long pages. On Unit frames they are split by frame.
- Every slider shows its default, and right-click resets it.
- Preview comes first on its page, and is grey while its part is off.
- Combat text options sit under the side they belong to.
- "Show errors" opens a window you can copy from.
- Dropdowns close when you click elsewhere.
- Look and "Blood health bars" are on the General page. The Cooldowns page is now called Class panel.
- The level-up banner moves with Move frames, in place of its distance slider.
- With the chat hidden, OxUI's messages show in the middle of the screen.
- Removed: the "Reset positions" buttons, the extra "Move frames" buttons, "Hide bag buttons" on the Minimap page (still in Hide anything), OxUI's font on Blizzard's damage numbers, and the chat message on level-up.

Changed

- Tokyo Night is the default style. The style you use now stays.
- Class panel: long cooldowns have the larger icons now. Sizes you set yourself stay.
- Consumables start on top of the player frame, unless you moved them.
- The loot feed starts further left, clear of a long quest tracker, unless you moved it.
- Target frame: the cast bar sits above the frame and stays put.
- Casts you can't interrupt are grey with a shield. An interrupted cast turns red and says who did it.
- With Leatrix Plus's "Enhance tooltip" on, OxUI leaves unit tooltips and their position to it.

Fixed

- Food stops pulsing once you are Well Fed.
- Combat text: late hits and poison hits show the right icon.
- Hidden Blizzard frames no longer come back after a fight.
- Micro menu errors when one of its buttons hides.
- Class panel: the attack timer no longer overlaps the buff bar above it.
- New characters start with OxUI's action bars and a larger chat in the bottom left corner: OxUI makes them an "OxUI" Edit Mode layout, as Blizzard's presets can't be changed.
- In that layout, Action Bars 6 to 8 stack above the others, and bars 5 and 4 sit left and right of them, once you switch them on.
- The gryphons and the dividers between action buttons are gone.
- A small dark square from Blizzard's empty micro menu no longer shows at the bottom of the screen.
- Lined-up action bars stay clear of the experience bar.
- The chat opens on the General tab the first time.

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
- Every adjustment slider applies at once, no reload.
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
