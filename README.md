![AutoMacros logo](https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/logo.png)

# AutoMacros

Draggable macros for your consumables that always use the best item in your bags.
Works in **WoW Forever**, **Classic Era**, **TBC Anniversary**, **MoP Classic** and **retail**.

[![CurseForge](https://img.shields.io/curseforge/dt/1769719?logo=curseforge&label=CurseForge&color=F16436)](https://www.curseforge.com/wow/addons/automacros) [![Latest release](https://img.shields.io/github/v/release/goldenpipes/AutoMacros?include_prereleases&label=download)](https://github.com/goldenpipes/AutoMacros/releases) [![Changelog](https://img.shields.io/badge/changelog-read-blue)](https://github.com/goldenpipes/AutoMacros/blob/master/CHANGELOG.md) [![Built with Claude](https://img.shields.io/badge/built%20with-Claude-D97757?logo=claude&logoColor=white)](https://www.anthropic.com/claude-code)

AutoMacros keeps one macro for each kind of consumable (health and mana items, food, water,
bandages, buffs and more) pointed at the best item you carry. Put the macros on any action bar
you like: no extra bar to place, unlike AutoBar.

## New features

**1.16.1** (2026-12-24)
- Bar tooltips show the right item name with ForeverPlusPlus installed.
- **Shields**: mages also get Frost, Ice and Mage Armor; Demon Skin and Frost Armor are left out once you know the better armor.

**1.16.0** (2026-12-22)
- Druids: the Mount button leaves a shapeshift form before mounting.
- **Combine food and water into one button** (optional): one Food & Drink button for food, water and items that do both.
- EllesmereUI: the Buttons page in two columns, and each settings page in the sidebar.
- WoW Forever: Morning Glory Dew always counts as water.

**1.15.1** (2026-12-21)
- **Swap after combat** is on by default, and the trinket waiting to go on shows on its button.
- Mini cooldown icons are a little larger, with a pixel between the trinket row's icons.

**1.15.0** (2026-12-21)
- **Swap after combat** for the trinket buttons (Per-Button Overrides): a trinket picked in combat goes on when it ends.
- **Restore Health / Mana / Power** use a worn trinket that restores it first whenever it is ready.
- **Restore Power** (was Rage Potion): rage, energy and focus items such as Thistle Tea.
- **Cooldowns in popouts**, and mini cooldowns on Trinket 1 for the trinkets you aren't wearing.
- Mini cooldown numbers follow **DaylightUI**'s cooldown number color and font.

**1.14.1** (2026-12-19)
- Items in your reagent bag (Demonic Rune) show on their buttons.
- **Stratholme Holy Water** is on Explosives, crossed out while your target isn't undead.
- **Shields** for shamans: Lightning, Earth and Water Shield.

**1.14.0** (2026-12-18)
- **Item order** for each button: best first or last, lowest or highest count first, or last used first.
- **Automatic** item order: of items that are as good as each other, the button uses up the smallest stack first.
- **Hearth/Teleport** holds every teleport; mages right-click one for its portal. Its icon sits in the teleport's
  corner with your reagent count (gray when you can't cast it).
- **Class Buffs** for Druids, Mages and Priests: left-click your target, right-click the group buff.
- **Popout direction** (was Opens): the preview in a button's drawer now opens the same way.

**1.13.1** (2026-12-17)
- **Weapon Buff** lists Shaman weapon imbues (Rockbiter, Flametongue, Frostbrand, Windfury) and Forever's mage imbue
  scrolls.

**1.13.0** (2026-12-17)
- **Buttons you swap things with** (trinkets, weapons, seals, blessings, aspects, demons, tracking) keep the one you
  used before nearest the button in the popout.
- **Shields** button for Paladins, Priests, Mages and Warlocks: your absorb and immunity spells on one button.
- **Popout order** for each button: best first or last used first.
- **On-Click Action** (was "Clicking an item") and the other Per-Button Overrides are on the Buttons page now: the
  arrow on a button's row opens them right under it. Each button's icon is on its row, to drag onto a bar.
  A setting you changed has an arrow to reset it.
- **Student Fodder** is on Restore Health and Restore Mana, and the **Un'Goro crystals** are on the buttons they fit
  (Crystal Charge on Explosive, for example).
- **Main Hand / Ranged Weapon:** in combat, the weapon you swap away from is back in the popout.

**1.12.1** (2026-12-15)
- Lighter while you play: far less work when you loot, in combat and with tooltips open.

**1.12.0** (2026-12-15)
- **Main Hand** button: swaps your main hand between two weapons, in combat too.
- **Ranged Weapon** button: the same for wands, bows, guns, thrown weapons and relics. The popout shows each wand's
  type of damage.
- **Gear with a Use effect** (helmets, boots, rings, weapons) goes on the button its effect fits.
- **Off-hand** button: every off-hand item you carry that has a Use effect, in one place.
  They are also still on the button their effect fits (Ley Orb on Restore Mana).
- **Quest Item** has every quest item you can use, and picks up an item that begins a quest by itself.
- **Weapon Swap** leaves those items alone, and its popout lists a dual wielder's second weapon.

**1.11.0** (2026-12-13)
- **Off-hand items with a Use effect** (Skull of Impending Doom, Ley Orb) go on the button their
  effect fits, like a potion. A click puts one on if you aren't holding it, the next uses it.

**1.10.0** (2026-12-11)
- **Works on every client language**: German, French, Spanish, Portuguese, Russian, Korean and
  Chinese clients now sort items onto buttons (it only worked in English before). Settings and
  messages are still in English.
- **Not tested in game on these languages yet. Please report anything that lands on the wrong
  button, or doesn't show up at all**: preferably on
  [GitHub Issues](https://github.com/goldenpipes/AutoMacros/issues), or in the
  [CurseForge comments](https://www.curseforge.com/wow/addons/automacros). Say your client
  language and the item's name.

**1.9.0** (2026-12-07)
- **Keep a companion out** (General > Companion, per character, off by default): calls out a
  random favorite, any pet, or the last one you had, after loading screens, combat, flights and
  dismounting. WoW Forever and other versions with a pet journal.
- **Companion** and **Mount** buttons: a random favorite, or pick one of your favorites in the
  popout.
- Popouts no longer list the item the button already uses.

**1.8.1** (2026-12-07)
- No more short freezes when your buttons update (after looting, using an item, moving a button).
- `/amac perf` shows how long each update takes.

**1.8.0** (2026-12-07)
- **Blessings** button (Paladins): left-click casts the blessing picked in the popout, right-click
  its Greater Blessing on your target.
- **Seals** button (Paladins): left-click puts on the seal picked in the popout, right-click casts
  Judgement. Seals already on your bars stay out of its popout (a per-button setting).
- Pin several popouts open at once.

**1.7.0** (2026-12-05)
- **Camping** button (WoW Forever): campfire kits, First Aid Kit, Lodestone, Fish Bowl, the Cozy Sleeping Bag and the
  other camp features. They were on Other Buffs before.

**1.6.0** (2026-11-27)
- Hold **Shift** while dropping an item from your bags onto a button to put that item on it.
- Quest items the game doesn't mark as quest items (such as the Bug Catching Net) go on the
  Quest Item button.

**1.5.2** (2026-11-25)
- Tooltips on empty buttons no longer blink with DaylightUI's Rich tooltips.

**1.5.1** (2026-11-24)
- Potions, food and drink no longer go missing from their buttons while an addon such as
  DaylightUI shortens item tooltips.
- Cooldowns and mini cooldowns count in plain seconds only from 99 down.
- Items already sorted are only checked again after a game patch.

**1.5.0** (2026-11-21)
- **DaylightUI support:** the popout and settings previews can match your DaylightUI action
  buttons (border, shadow, hover, accent color), switchable under General > Appearance.
- AutoMacros' settings also appear in DaylightUI's own options window (`/dui`).

**1.4.0** (2026-11-21)
- **Bandage** switches to your best bandage while Cannibalize or Rapid Regeneration is on
  cooldown, then back to the spell when it's ready.
- **Mini cooldowns:** small icons over a button with the seconds left: Recently Bandaged,
  Cannibalize / Rapid Regeneration, and the Healthstone's cooldown. Switch them off on the
  Popout page for all buttons, or on the Buttons page for one at a time.
- **Restore Health** flashes while a Warlock carries no Healthstone.
- Cooldowns on AutoMacros buttons count in plain seconds from 99 down instead of "1:29".

**1.3.0** (2026-11-11)
- **Summon Demon** (Warlocks) and **Aspects** (Hunters) buttons.
- **Raid Marker** button: raid icons on your target or the ground, plus pings.
- **Pin a popout** open with the pin at its end, and drag the pin to move it anywhere.
- Popout settings: **Show with** a modifier key, and a Hover color per button.

**1.2.0** (2026-11-08)
- **Fishing**, **Trinket 1 / 2** and **Weapon Swap** buttons.
- Popouts open away from your other bars by themselves.

**1.1.0** (2026-11-07)
- **Openable Items** button: clams, crates and boxes, with Pick Lock or the cheapest
  skeleton key for locked ones.

[See the full changelog](https://github.com/goldenpipes/AutoMacros/blob/master/CHANGELOG.md) for every version.

## Features

- **One macro per kind of item**, always using the best one you carry (the highest level you
  can use). Macros are only rewritten out of combat.
- **Popout:** hover a button to see every item it can use. Click one to use it, make it the
  button's item, or both (your choice, for all buttons or each button on its own); this works
  in combat too. Each popout opens toward the middle of the screen, or the way you set it
  (moving a button between a vertical and a horizontal bar sets it back to automatic).
- **Learns your items:** consumables are sorted onto the right button by themselves, from what
  the game says about them. Each item is checked once and again only if the game changes it.
- **Makes what you're missing:** Restore Health and Restore Mana conjure a Healthstone or mana
  gem when you can make one and carry none.
- **Empty buttons stay useful:** when you run out, the button keeps a placeholder icon, gets a
  highlight (a solid border or a soft glow, in your color), and its tooltip says what's missing.
- **Your own buttons:** drop any items or spells onto the + on the Buttons page.
- **Keeps a companion out** if you switch it on: a random favorite, any pet, or the last one
  you had. Never in combat, while mounted, stealthed or eating, and not in dungeons unless you
  say so.
- **Works with any action bar addon:** the buttons are ordinary macros, so they go on
  Blizzard's bars or any bar addon's (Bartender, Dominos, ElvUI, EllesmereUI, DaylightUI and others). The
  popout and highlight find the buttons wherever they are.
- **Saves macro slots:** class buttons go in the character macro tab, everything else in the
  shared tab.
- **Settings** in Esc > Options > AddOns > AutoMacros, with live previews. On game versions
  that EllesmereUI supports, the settings also appear inside EllesmereUI's own settings
  window, in its style, and the popout can match your EllesmereUI action bars. With
  DaylightUI the same goes for DaylightUI's options window and action buttons.
- Lightweight: no libraries needed. Work happens when your bags or bars change, not on a timer.

## Buttons

| Recovery | Food & drink | Buffs and debuffs | Utility | Gear | Class | Group |
|---|---|---|---|---|---|---|
| Restore Health | Food | Agility, Intellect, Stamina, Strength, Spirit | Hearth/Teleport | Trinket 1, Trinket 2 (use it; swap trinkets in the popout) | Class Buffs (Druid, Mage, Priest) | Raid Marker (left-click marks your target, right-click places it on the ground; pings too) |
| Restore Mana | Water | Armor, Resistance, Haste, Spell Power | Quest Item | Weapon Swap (two-hander, or one-hander and shield / second weapon) | Mage Comprehend scrolls |  |
| Restore Power (rage, energy, focus) | Food & Drink | Other Buffs | Explosives | Main Hand (swaps between your last two main-hand weapons) | Warlock Summon Demon |  |
| Bandage | Buff Food | Flask | Professions | Ranged Weapon (swaps between two wands, bows, guns or relics) | Hunter Aspects |  |
| Debuff Cure | | Weapon Buff | Tracking | | Paladin Blessings (right-click: Greater Blessing), Paladin Seals (right-click: Judgement) |  |
| | | Enemy Debuff (nets, glue, Bag of Marbles) | Utility Buff (speed, immunity, escapes) | | Shields (Paladin, Priest, Mage, Warlock) |  |
| | | | Openable Items (clams, crates, lockboxes) | | |  |
| | | | Fishing (puts your pole on and your weapons back; lures in the popout) | | |  |
| | | | Camping (WoW Forever: campfire kits, First Aid Kit, Lodestone, sleeping bags and other camp features) | | |  |
| | | | Off-hand (off-hand items with a Use effect) | | |  |
| | | | Companion, Mount (a random favorite, or one picked from your favorites) | | |  |

A button turns itself on the first time you carry (or know) something for it, and stays on
after that. Switch buttons on or off on the Buttons page, or with `/amac add` / `/amac remove`.

Prefer fewer buttons? Switch on **Combine class-related buffs into one button** on the Buttons page:
one Buffs button then takes the buffs that suit your class (Intellect, Spirit, Stamina and Spell
Power for a Mage, say, plus armor, resistance, haste and other buffs), in place of the separate
buff buttons. Tick or untick each kind of buff to change what it takes.

## Screenshots

**Buttons:** turn buttons on, drag them onto your bars, make your own

![Buttons page](https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/screenshots/buttons.png)

**Popout:** how it opens, what a click does, how it looks

![Popout page](https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/screenshots/popout.png)

**Highlight:** how empty buttons stand out

![Highlight page](https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/screenshots/highlight.png)

**General:** tooltips, chat messages, learned items

![General page](https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/screenshots/general.png)

## Installing

Install it with the CurseForge app ([AutoMacros on CurseForge](https://www.curseforge.com/wow/addons/automacros)), or by hand:

1. Download `AutoMacros-<version>.zip` from the Files tab on its
   [CurseForge page](https://www.curseforge.com/wow/addons/automacros) or from
   [GitHub Releases](https://github.com/goldenpipes/AutoMacros/releases).
2. Extract it into your AddOns folder, so you end up with
   `World of Warcraft\_forever_\Interface\AddOns\AutoMacros\AutoMacros.toc` (or the same
   under `_classic_era_`, `_anniversary_`, `_classic_` or `_retail_` for the other games).
3. Log in. A welcome window shows the buttons found for you: drag them onto your bars, or
   later from the Buttons page in the settings.

## Commands

`/amac` and `/automacros` both work.

| Command | What it does |
|---|---|
| `/amac` | Open the settings at the Buttons page |
| `/amac update` | Update now and print what each macro is using |
| `/amac options` | Open the settings (first page) |
| `/amac welcome` | Show the welcome window again |
| `/amac list` | List every button and whether it is on |
| `/amac add <name>` / `/amac remove <name>` | Switch a button on or off (off deletes its macro) |
| `/amac assign <item> <name>` | Put an item on a button by hand (item ID or shift-click link); or hold Shift and drop the item on the button |
| `/amac unassign <item>` | Take an item off the button it was learned for |
| `/amac learned` | Show the items learned so far |
| `/amac next` | Mages: switch to the next untranslated scroll |
| `/amac popout` | Switch the hover popout on or off |
| `/amac names` | Show or hide the macro names on buttons |
| `/amac pet` | Keep a companion out on this character, on or off |
| `/amac fallback` | Food / Water use Food & Drink items when you are out (on by default) |
| `/amac glow` | Switch the empty-button highlight on or off |
| `/amac tooltip` | Clean or stock tooltip on empty buttons |
| `/amac style reset` | Put the look back to its defaults |
| `/amac status` | Saved-data and EllesmereUI status |
| `/amac debug` | What the addon sees on your bars (handy for bug reports) |
| `/amac perf` | Time each update and print the slow ones (type again to stop) |

## Reporting problems

Open an [issue on GitHub](https://github.com/goldenpipes/AutoMacros/issues) with what you
did, what happened, and what `/amac debug` printed.
Lua errors are printed once in chat with the part of the addon they came from.

## License

[MIT](https://github.com/goldenpipes/AutoMacros/blob/master/LICENSE): free to use, change and share, as long as the copyright notice comes along.
