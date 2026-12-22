<img src="Media/logo.png" alt="OxUI logo: a forged-iron ox head with glowing amber eyes on parchment, in an iron frame" width="128" align="right">

# OxUI

An opinionated fantasy UI for WoW: Forever. Forged-iron frames, aged-paper banners, charcoal panels and
steel-blue bars. Or one of the flat themes, if you'd rather. Every part can be switched off on its own.

## Getting started

Type `/ox` (or open OxUI from the addon compartment) for the settings window. `/ox help` lists every command.

**Move frames** (bottom left of the settings, or `/ox unlock`) shows a handle on everything that can move:
unit frames, party, class panel, cast bar, action bars, minimap, XP bar, chat, quest tracker, buffs, debuffs and
the poison button. Dragging snaps to a grid; hold **Shift** to place freely. Right-click a handle to put that
one thing back. Move mode locks itself when combat starts.

## What it changes

- **Styles**: Forged iron (default), Gold, and four flat themes: Tokyo Night, Nord, One Dark Pro and
  Black'n'White. Bar colors, fonts and title strips follow the theme.
- **Unit frames**: player, target, target of target and pet, with blood-red health bars (optional), incoming
  heals shown past the end of the health bar (your own heal brighter), and a warm firelight on your portrait while
  you rest by a campfire.
- **Party frames**: OxUI's own, with debuffs (colored by dispel type), leader icon and range fading.
- **Raid frames**: Blizzard's, restyled in place. Everything they do keeps working.
- **Class panel**: above the action bars, for every class. Your self-buffs and their reminders (stance, aspect,
  armor, blessings, totems), one main bar (Slice and Dice, seal, Battle Shout, Auto Shot, swing timer, the
  five-second rule or a weapon imbue) and the cooldowns you've learned. The cast bar sits inside it.
- **Action bars**: one look for every bar, bars lined up under each other, size in percent.
- **Minimap**: square, with the zone on a banner, clock and coordinates underneath, a drawer for addon
  buttons and a micro menu strip.
- **Loot**: a loot window at the cursor, a feed of what you looted that fades away, and roll cards showing who needed, who greeded and what they rolled. Try it alone with `/ox loot test`.
- **Chat, tooltips, quest tracker, XP bar, buffs, level-up banner**: all in the same look.
- **Character sheet**: the enchant on each item, written next to its slot.
- **Upcoming**: one more tab in the spell book (P) with the new spells and higher ranks ahead of you, by level,
  with prices.
- **Poison button** for rogues: left-click poisons your main hand, right-click your off hand.
- **Other addons**: Pointy and Baganator (on Baganator's "Blizzard" skin) are restyled to match.

## Hide anything

The **Hide anything** page lists what you can switch off with a tick: the whole minimap,
tracking and mail buttons, zone text, red error messages, talking heads, the boss loot banner, the loss of control
alert, the durability figure, the raid manager, the quest tracker, the chat side buttons and more.

Not sure what something is? Hover it and type `/ox what`.

## Notes

- Settings are saved for your account; a few (like the poison button's spot) per character.
- Some changes need a reload; the settings window lights up its **Reload UI** button when they do.
- In combat the Forever client hides some values from addons, so a few timers fall back to what OxUI saw
  you cast.

## License

MIT, see [LICENSE](LICENSE). The bundled font is Hack Nerd Font Mono; see
[Media/FONT-LICENSE.md](Media/FONT-LICENSE.md). Trainer spells and prices come from What's Training? by Sveng
(MIT, see [Media/WHATSTRAINING-LICENSE.txt](Media/WHATSTRAINING-LICENSE.txt)).
