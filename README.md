<img src="Media/logo.png" alt="OxUI logo: a forged-iron ox head with glowing amber eyes on parchment, in an iron frame" width="128" align="right">

# OxUI

A UI for WoW: Forever, in one of five flat themes, or with iron frames and parchment banners. Every part
can be switched off on its own.

## Getting started

Type `/ox` (or open OxUI from the addon compartment) for the settings window.

**Move frames** (bottom left of the settings) shows a handle on everything that can move:
unit frames, party, class panel, cast bar, breath bars, action bars, minimap, XP bar, chat, quest tracker, quest timers,
buffs, debuffs, consumables and the level-up banner. The settings window hides until you lock the frames. Dragging snaps to a grid; hold **Shift** to place freely. Right-click a handle to put that
one thing back. Move mode locks itself when combat starts.

## What it changes

- **Styles**: Warcamp (default: riveted iron straps, dark cloth and leather), Forged iron, Gold,
  Warband (riveted iron, ivory horns, red cloth), Dead Channel (cyberpunk HUD with cut corners and holograms),
  Void (obsidian shards, violet light and a black sun), Shinobi (lacquer and red cord, paper scrolls, kunai and a fox mask), Third War (Warcraft III: castle stone, gold, gems and chains), and five flat themes: Tokyo Night, Nord, One Dark Pro,
  Black'n'White and Neon. Bar colors, fonts and title strips follow the theme.
- **Bar textures**: each bar (health, mana, cast, XP and so on) has the look's texture or one you pick, some of them moving liquids.
- **Unit frames**: player, target, target of target, focus and pet, with blood-red health bars, incoming
  heals past the end of the health bar, everyone's debuffs and buffs on your target and focus (yours first, magic buffs to purge in blue), and firelight on your portrait while you rest by a campfire.
- **Party frames**: OxUI's own, with debuffs (colored by dispel type), leader icon and range fading.
- **Raid frames**: Blizzard's, restyled in place.
- **Nameplates**: OxUI's own, with cast bar, your debuffs, threat, level and class colors. Friendly players and NPCs can
  show just their name.
- **Class panel**: above the action bars, for every class. Your self-buffs and their reminders (stance, aspect,
  armor, blessings, Battle Shout, weapon imbue, totems), one main bar (rage, Slice and Dice, seal, Auto Shot, swing timer, the
  five-second rule or a caster's shield) and the cooldowns you've learned: short ones in one row, long ones in a
  larger row below. Trinkets, potions and your racial are there too, and a movable
  bar of clickable consumables that glow when missing. Procs burn above the panel: talent buffs like Clearcasting or Shadow Trance, strikes like Overpower or Riposte while you can use them, and any skill you add. Your debuffs on the target are bars above the target frame. Pick and order everything in the settings. The cast bar sits inside it.
- **Quick menu**: a button that opens on hover, for sound volumes, auto loot, nameplates and camera distance. A click
  mutes the game.
- **Timers**: breath, fatigue and Feign Death bars that match the cast bar, and a stopwatch bar for timed quests.
- **Action bars**: one look for every bar, bars lined up under each other, size in percent.
- **Minimap**: square, with the zone on a banner, clock and coordinates underneath, a drawer for addon
  buttons, a micro menu strip and the current biomes in the zone name's tooltip.
- **Loot**: a loot window at the cursor, a feed of what you looted, and roll cards with everyone's choice and number.
- **Combat text**: your hits, heals and what hits you, with icons, in place of Blizzard's floating numbers. Your hits show
  beside you, over the enemy's nameplate, or both.
- **Highlighter**: herbs, ore, chests and quest objects in front of you get an icon above them (English client).
- **Waypoint**: click a quest in the tracker and a pillar of light in the world shows the way, with the distance.
- **Chat, tooltips, quest tracker, XP bar, buffs, level-up banner**: all in the same look.
- **Character sheet**: the enchant on each item (or that it lacks one) written next to its slot, with item level and durability on the icon.
- **Upcoming**: one more tab in the spell book (P) with the new spells and higher ranks ahead of you, by level,
  with prices.
- **Map tab**: the zone map in a chat tab, following you. Drawn or terrain, with Questie's icons. Wheel zooms, drag looks around, Shift-M opens it.
  In dungeons it shows their floors, with maps by Santiago Reyes (Atlas de Azeroth: Forever) and others, from the
  DungeonJournal addon by Exehn. The bosses and the places of the Crest of Lordaeron are marked.
- **Bug grabber**: Lua errors from any addon, kept in a chat tab of their own.
- **Other addons**: Pointy and Baganator (on Baganator's "Blizzard" skin) are restyled to match, and RestedXP
  guides get an OxUI theme. Blizzard's popups, Esc menu, and quest, vendor, mail and trainer
  windows match too.

## Hide anything

The **Hide anything** page lists what you can switch off with a tick: zone text, red error messages, talking heads, the boss loot banner, the loss of control
alert, the durability figure, the raid manager, the quest tracker and more.
The minimap, its buttons and the chat buttons are hidden on their own pages.

## Notes

- Settings are saved for your account; a few (like which chat tabs you closed) per character.
- Some changes need a reload; the settings window lights up its **Reload UI** button when they do.
- In combat the Forever client hides some values from addons, so a few timers fall back to what OxUI saw
  you cast.

## License

MIT, see [LICENSE](LICENSE). The bundled font is Hack Nerd Font Mono; see
[Media/FONT-LICENSE.md](Media/FONT-LICENSE.md). Trainer spells and prices come from What's Training? by Sveng
(MIT, credited in [LICENSE](LICENSE)). The dungeon maps are not under this license; see
[Media/Dungeons/CREDITS.txt](Media/Dungeons/CREDITS.txt).
