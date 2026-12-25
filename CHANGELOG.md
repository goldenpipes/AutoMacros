# Changelog

AutoMacros uses [Semantic Versioning](https://semver.org/): the middle number goes up for new
features or changes, the last number for bug fixes only. Versions starting with `0.` were
the beta.

## 1.16.1 - 2026-12-24

### Fixed
- With ForeverPlusPlus installed, hovering a button on the action bar shows its item's name again, not the name and icon of an unrelated spell. (Thanks, CoopTroop_.)
- Shields: mages also get Frost Armor, Ice Armor and Mage Armor (and Molten Armor on TBC and MoP).
- Shields: Demon Skin is left out once you know Demon Armor, and Frost Armor once you know Ice Armor.

## 1.16.0 - 2026-12-22

### Added
- Druids: the Mount button leaves cat, bear and travel form before it mounts (/cancelform).
- "Combine food and water into one button" (Buttons page, Food & Drink, off by default): Food, Water and Food & Drink become one Food & Drink button that uses any of them. Buff Food stays its own button.

### Changed
- EllesmereUI: the Buttons page lays its categories out in two columns, as on DaylightUI; a button's settings open inside their column.
- EllesmereUI: each settings page (General, Buttons, Highlight, Popout) has its own entry in the sidebar under AutoMacros.
- Buttons page, Food & Drink: Buff Food first, then the combine switch, Food, Water and Food & Drink, with a note under them naming Enriched Manna Biscuit as an example (hover the link for its tooltip).
- Blizzard's settings: the "Combine..." checkboxes line up with the buttons' checkboxes.

### Fixed
- WoW Forever: Morning Glory Dew always counts as water.

## 1.15.1 - 2026-12-21

### Changed
- Trinket 1 and Trinket 2: "Swap after combat" is now on unless you turn it off in Per-Button Overrides.
- A trinket waiting to go on when combat ends shows on its button (top right, with a swap arrow) until it does.
- Mini cooldown icons are a little larger (48% of the button, was 42%) and sit a pixel further left, with a pixel between the trinket row's icons.

## 1.15.0 - 2026-12-21

### Added
- Trinket 1 and Trinket 2 have a "Swap after combat" setting in Per-Button Overrides (off unless you turn it on): a trinket you pick in their popout during combat goes on as soon as combat ends.
- Restore Health, Restore Mana and Restore Power use a worn trinket that restores it (Behemoth Bones), ahead of everything else while it is ready. While it cools down it sits grayed out at the end of the popout, and the button's mini cooldown shows its time (top left).
- Popouts show each item's and spell's cooldown, such as a trinket you used and then swapped out.
- Trinket 1 (or Trinket 2 when Trinket 1 is not on your bars) gets mini cooldowns along its top for every trinket you aren't wearing once it has 99 seconds or less left (up to four, soonest ready first).

### Changed
- Rage Potion is now **Restore Power**: rage, energy and focus items (Thistle Tea) share it. Your macro keeps its place on your bars.
- Trinket popouts no longer show the trinkets in gray.
- Mini cooldown times are centered on their icon, and white. With DaylightUI they follow its action bars' cooldown number color, font and outline, and change when you change them there.

## 1.14.1 - 2026-12-19

### Fixed
- Items in the reagent bag (Demonic Rune and other crafting reagents) were never found: buttons now look in it too.
- Shields: shamans get Lightning Shield, Earth Shield and Water Shield.
- Stratholme Holy Water was on Quest Item: it is now on Explosives (after your other explosives), with a red X over it while your target isn't undead.

## 1.14.0 - 2026-12-18

### Added
- **Item order** (in each button's drawer on the Buttons page, was Popout order) has more choices: Best first,
  Best last, Lowest count first, Highest count first and Last used first. First means nearest the button. The count
  orders only show for buttons that list items. They only sort the popout: the button itself still uses the best item.
- **Item order: Automatic** (for item buttons such as Food, Health or the buffs): best first, but of items that are
  as good as each other (the same required level) the smallest stack comes first, and the button uses it. Use up the
  last one of a kind and free a bag slot. Off until you pick it.
- **Hearth/Teleport** lists your Hearthstone, then every teleport you know, then your other travel items and gear.
  Mages: left-click a teleport to teleport, right-click it for the portal to the same place (the tooltip says so,
  only when you know that portal). Portals you know without their teleport are listed too.
- **Right-click icon:** popout items with a right-click (a teleport's portal, a Greater Blessing, a group buff) show
  that spell's icon in their corner, with how many casts your reagents allow (Rune of Portals, Arcane Powder ...).
  Out of reagents, it turns gray with a red glow. The "Right-click:" tooltip line (on the bar button and in the
  popout) also shows the reagent count, or "out of reagents" in red.
- Hearth/Teleport never lists the other faction's city teleports and portals.
- Shields: warlocks also get Demon Skin and Demon Armor (and Fel Armor on TBC).
- Mini cooldowns on the bar are drawn above neighbouring buttons, so the button above no longer covers them.
- **Class Buffs** button for Druids, Mages and Priests: Mark of the Wild, Arcane Intellect, Power Word: Fortitude,
  Divine Spirit and Shadow Protection. Left-click buffs your target, right-click casts the group version (Gift of the
  Wild, Arcane Brilliance, the Prayers). On retail and MoP these already
  reach the whole group, so there is no right-click there.

### Changed
- **Opens** is now called **Popout direction**.
- **Hearth/Teleport** always keeps your Hearthstone on the button, and its popout never reorders: a click uses what
  you click.
- Sorting a popout and finding a teleport's portal take less work.

### Removed
- The separate **Portals** button: the portals are on Hearth/Teleport now. Its macro is deleted once.

### Fixed
- **Buttons page:** the popout preview in an open button's drawer now opens the way the button's popout does. The
  button sits under its items when it opens up, as on your bars, and the preview changes as soon as you pick another
  **Popout direction**. Left and right show the button with as many items beside it as fit.

## 1.13.1 - 2026-12-17

### Fixed
- **Weapon Buff** now lists Shaman weapon imbues (Rockbiter, Flametongue, Frostbrand and Windfury Weapon; Earthliving
  on MoP and retail), first, before any stones or oils you carry. It casts your best rank, and switches itself on
  for Shamans.
- **Weapon Buff** now takes WoW Forever's mage imbue scrolls (Scroll of Imbue Chillknife, Lesser Flame, Striking and
  the rest), which went on other buttons before. Your items are sorted again once.
- Buttons that hold both spells and items (Shields) count the items you carry too when deciding to switch on.

## 1.13.0 - 2026-12-17

### Added
- **Shields** button (Class section) with your class's absorb and immunity spells: Divine Shield, Templar's
  Bulwark (WoW Forever) and Divine Protection; Power Word: Shield; Ice Barrier, Mana Shield, Ice Block, Fire Ward and Frost Ward; the Voidwalker's
  Sacrifice (while it is out) and Shadow Ward. A Limited Invulnerability Potion is listed after them, and stays
  on Utility Buff too.
- **Popout order**, per button: best first, or last used first (nearest the button).
- **Reset arrows** in Blizzard's and DaylightUI's settings windows: a setting you changed shows an arrow that
  puts it back to its default.
- **Student Fodder** (WoW Forever) is now on Restore Health and Restore Mana, like a rejuvenation potion. It is
  listed last, so the buttons use it by themselves only when you carry nothing else for them.

### Changed
- **"Clicking an item" is now called "On-Click Action".** Trinkets, Weapon Swap, Main Hand, Ranged Weapon and
  Raid Marker always act on the click, so theirs can't be changed.
- **Per-Button Overrides** moved from the Popout page to the Buttons page, in every settings window (Blizzard's,
  EllesmereUI's and DaylightUI's). The arrow on a button's row opens its own settings right under it. The arrow by a category's name opens or closes all of them in that category. Each
  setting shows what that button uses now.
- **Each button's icon is on its own row** of the Buttons page now, in place of the strip of icons at the top: drag
  it onto a bar from there. Opening a row shows the button's popout under its icon.
- **Un'Goro crystals** are no longer on Quest Item but where they help: Crystal Charge on Explosive, Crystal
  Restore on Restore Health, Crystal Force on Spirit Buff, Crystal Ward on Armor Buff, Crystal Yield on Enemy
  Debuff and Crystal Spire on Other Buffs.
- The **+** to make a button of your own is in the Buttons page's Custom section.
- **Buttons you swap things with** (both trinkets, Main Hand, Ranged Weapon, Seals, Blessings,
  Aspects, Summon Demon, Tracking): the one you used before is now nearest the button in the
  popout, so one click goes back to it. Every other button still lists the best one first.

### Fixed
- **Main Hand / Ranged Weapon:** in combat, the weapon you swapped away from was missing from the
  popout until the fight was over. It is now the first one, nearest the button.
- **Main Hand / Ranged Weapon:** after picking a weapon in the popout in combat, the first click on the
  button could do nothing. It now swaps back.
- **Item size** showed 10000% instead of 100% in DaylightUI's settings window.
- **Mini cooldowns** did not show unless you had once changed them for a single button.
- A pinned popout could use something else than its icon showed after you picked from it.

## 1.12.1 - 2026-12-15

### Fixed
- **Lighter while you play.** Nothing looks or works differently; the addon just does less:
  - A stack getting bigger or smaller (looting, eating, drinking) no longer goes through all your
    buttons, only a new, moved or used up item does.
  - With any tooltip open, the addon read its text on every frame. Now it only does on one of your
    own empty buttons.
  - In combat, the small cooldown icons and countdowns ask the game far fewer questions on every
    global cooldown, and no longer listen to your buffs unless a Bandage or Aspects button is on
    your bars.
  - Each update asks about your spells, and goes through your action bars, once instead of several
    times.

## 1.12.0 - 2026-12-15

### Added
- **Main Hand** button, in the Gear group: each click swaps your main hand between the last two
  weapons you held there, in combat too. Your off hand stays as it is. The button shows the weapon
  you are holding; its popout has the other weapons you carry. With a one-hander it swaps
  one-handers, with a two-hander two-handers. Profession tools (Mining Pick, Skinning Knife,
  Blacksmith Hammer, Arclight Spanner) are left out. It turns itself on for melee classes with a second
  weapon in their bags; others can switch it on in the settings.
- **Ranged Weapon** button (WoW Forever, Classic Era, TBC), in the Gear group: the same swap for the
  ranged slot, in combat too. Casters can change wands for another type of damage, and Hunters can
  put on a spare when Nefarian calls them, so the call breaks the spare and not their good one.
  Thrown weapons and relics (idols, librams, totems) work too. In the popout each wand has its
  type of damage written on it (Fire, Frost, Shadow, ...), read from its tooltip, and until you have
  held two wands the button swaps to one of another type first.
- **Gear with a Use effect goes on buttons**: helmets, cloaks, boots, rings, weapons and the rest
  are sorted by what they do, like off hands since 1.11.0 (run speed on Utility Buff, mana on
  Restore Mana). Gear that fits no other button goes on Enemy Debuff if it is used on a target,
  else on Utility Buff. Worn, a click uses it; not worn, a click puts it on (armor can't be
  changed in combat) and the next one uses it. Trinkets stay on the Trinket buttons.
- **Off-hand** button, in the Utility group: every off-hand item you carry that has a Use
  effect, whatever it does, found by reading its tooltip. Worn, a click uses it; not worn, a
  click puts it on and the next click uses it. The same items are still on the button their
  effect fits too (Ley Orb on Restore Mana, Skull of Impending Doom on Utility Buff).
- WoW Forever: Elemental Attractor goes on Quest Item by itself.
- **Picking up an item that begins a quest puts it on the Quest Item button** right away (after
  combat if you are fighting), so one click starts the quest. Gear that begins a quest counts too
  (Monogrammed Sash): the click starts the quest instead of putting it on. Once you have taken the
  quest, the item leaves the button.
- The copyable list of learned items (General page) shows the item number of everything you added
  by hand, so you can send it in to have the item added for everyone.

### Changed
- Every quest item with a Use effect goes on **Quest Item**, and only there. Before, one whose
  effect fits another button (a heal, a buff, swim speed) was on that one instead. This includes
  everything the game files as a quest item, such as Juju Power; Shift+drop one on another
  button to put it there instead.

### Fixed
- **Weapon Swap** no longer lists held off-hand items with a Use effect, and no longer takes one
  as your normal off hand when you put it on to use it. If it had already done so, wear your
  one-hander with your normal shield or off hand once and it learns them again.
- **Weapon Swap** stopped working after you held a quest item in both hands (Torch of Retribution):
  it was taken for your two-hander. Those no longer count, and when the two-hander you wore last is
  gone (sold, banked) the button uses the best one you carry. With no two-hander in your bags it
  shows your shield (or other off hand), and a click puts your one-hander and shield on.
- Weapon Swap's popout now lists your second one-hander when you dual wield.

## 1.11.0 - 2026-12-13

### Added
- **Off-hand items with a Use effect go on buttons**, the button their effect fits, like a
  potion: Skull of Impending Doom (run speed) on Utility Buff next to Swiftness Potion, Ley Orb
  (mana) on Restore Mana. Worn, a click uses it. Not worn, a click puts it on and the next click
  uses it. With a two-hander in your hands, your one-hander goes on with it (the game won't put
  an off hand on over a two-hander); with no one-hander in your bags it stays off the button
  until you have one. Ones you're not wearing come after everything else on the button.

### Fixed
- A popout with only one item in it never opened: since 1.9.0 the item a button already uses
  isn't listed, so for example the trinket buttons with one spare trinket in your bags never
  popped out.

## 1.10.0 - 2026-12-11

### Added
- **Works on every client language.** Items are sorted onto buttons by reading their tooltips,
  which until now only worked in English: on other clients, potions, scrolls, food and the rest
  never showed up. Now German, French, Spanish (Spain and Mexico), Portuguese (Brazil),
  Russian, Korean and Chinese (Simplified and Traditional) clients sort items too. Items you
  carry are sorted again once after updating. (The settings and messages are still in English.)
- **Help wanted:** these languages have not been tested in game yet. If an item lands on the
  wrong button or doesn't show up, please report it, preferably on GitHub
  (https://github.com/goldenpipes/AutoMacros/issues), or in the CurseForge comments
  (https://www.curseforge.com/wow/addons/automacros). Include your client language and the
  item's name.

### Fixed
- The companion is no longer called out while you eat or drink on a non-English client.
- A mana item that costs health (Demonic Rune) could be put on Restore Health on a non-English
  client.
- The mage's Comprehend Scroll button is recognised on a non-English client.

## 1.9.0 - 2026-12-07

### Added
- **Keep a companion out.** Switch it on under General > Companion (or with `/amac pet`), for
  each character. Pick which one: a random favorite (any pet if you have no favorites), any pet
  at random, or the last one you had out. It calls one out after a loading screen, combat, a
  flight, dismounting, dying or leaving stealth, never while you're in combat, mounted,
  stealthed, casting or eating and drinking, and not in dungeons and raids unless you tick "Also
  in dungeons and raids". A pet you send away stays away until the next of those. Works where
  the game has a pet journal (WoW Forever); off until you switch it on.
- **Companion** and **Mount** buttons (Utility, off until you switch them on): click to call
  out a companion or ride a mount (a click while mounted gets you off). Their popouts hold
  "Random favorite" (the default) and your favorites (every one if you have none marked), A-Z.
- **Look Here** ping on the Raid Marker button (the game's plain ping), with the other pings.

### Fixed
- Popouts no longer list the item or spell the button already uses (it showed twice: on the
  button and in the popout). Every button.
- Trinket 1 and Trinket 2 popouts no longer list the trinket worn in the other slot.

### Removed
- The Popout page's **Selected border** and **Selected border size** settings: the item in use
  is no longer in the popout, so nothing is marked. (Weapon Swap still marks the weapons you
  wear, and a pinned popout's pin turns gold, in the color you had set.)

## 1.8.1 - 2026-12-07

### Fixed
- **Short freezes (50-70 ms) whenever your buttons updated**, e.g. after looting, using an
  item or moving something on your bars. Working out which way each popout opens read every
  action button's position again for every popout, and every update re-dressed all the popout
  items. Both now happen only once per update, and the items only when their look can have
  changed.

### Added
- `/amac perf` times each update and prints any that take over 5 ms, with what started it and
  its slowest steps. Type it again to stop.

## 1.8.0 - 2026-12-07

### Added
- A **Blessings** button for Paladins. Pick a blessing in its popout; a left-click casts it, a
  right-click casts its Greater Blessing on your target (when you know it), and the tooltip
  says which. Right-clicking a blessing in the popout casts the Greater one too. Only
  blessings that have a Greater one are on it: Might, Wisdom and Kings on WoW Forever (also
  Salvation, Light and Sanctuary on Classic Era and TBC).
- A **Seals** button for Paladins. Pick a seal in its popout; a left-click puts it on, a
  right-click casts Judgement. Right-clicking a seal in the popout casts Judgement too. On WoW
  Forever: Righteousness, the Crusader, Justice, Light, Wisdom, Command and Fury. Seals you
  already have on an action bar are left out of its popout; switch that off (or on for another
  spell button) under Popout > Per-Button Overrides, "Leave out spells on your bars".
- **Pin several popouts at once.** Pinning one no longer stops other buttons' popouts from
  opening, so you can keep up to six open, each where you dragged it.

### Changed
- Lighter in raids and combat: the addon now reacts only to your own auras, handles bursts of
  cooldown events once per frame, only looks at the bar buttons holding its macros, and no
  longer refreshes its buttons whenever any item info loads (only for items in your bags).
- Its cooldown, aspect and bandage watchers now listen only while a button that needs them is
  on your bars, and the check for drag-and-drop onto your bars runs only while something is on
  the cursor.

## 1.7.0 - 2026-12-05

### Added
- A **Camping** button (WoW Forever) for campfire kits and the camp features you place round
  the fire: First Aid Kit, Lodestone, Fish Bowl, Mana Well, Incense Candle, Faction Banner,
  Reagent Bot and the rest, and the Cozy Sleeping Bag. They showed up on Other Buffs before
  (the sleeping bag on no button); items you carry are sorted
  again once after the update.

## 1.6.0 - 2026-11-27

### Added
- Put any item on a button yourself: hold Shift while you drop it from your bags onto the
  button on your action bar. The button stays where it is (a plain drop still replaces it, as
  always). Dropping an item on a button's icon on the Buttons settings page works too.
  `/amac unassign <item>` takes it off again.
- A built-in list of items used for quests that the game doesn't mark as quest items. These
  go on the Quest Item button. So far (WoW Forever): Bug Catching Net ("My Little Friends" in
  Swamp of Sorrows) and Empty Bait Cage. The Bug Catching Net is only on the button while
  "My Little Friends" is in your quest log; you keep the net after the quest, and it leaves
  the button then.

## 1.5.2 - 2026-11-25

### Fixed
- The tooltip of an empty button, and of Water and Food with their right-click line, blinking
  with DaylightUI's Rich tooltips.

## 1.5.1 - 2026-11-24

### Fixed
- Cooldowns on AutoMacros buttons showed plain seconds from 129 down after the first one,
  instead of "1:29" and plain seconds only from 99.
- Mini cooldowns count the same way: "1:45" above 99 seconds, plain seconds from 99 down
  (they showed 120, 119...).
- Potions, food and drink missing from their buttons while an addon changes item tooltips
  (DaylightUI shortens "Restores 455 to 585 mana" to "455-585 mana"). Items are now read
  from the game's own text.

### Changed
- Items already sorted are only checked again after a game patch, not every session.

## 1.5.0 - 2026-11-21

### Added
- **DaylightUI support**: with DaylightUI's Action Bars on, popout items look like your
  DaylightUI action buttons: its frame (border style, corners, shadow, border color), icon
  zoom, inner shadow, and its hover and pressed shades. A "Use DaylightUI styling" switch
  under General > Appearance turns it off. Color settings can use DaylightUI's accent.
- **AutoMacros in DaylightUI's options window**: all four pages (General, Buttons, Highlight,
  Popout) as a plugin section in `/dui`, with the previews, the learned items list and your own
  buttons. `/amac` opens it there when DaylightUI is installed (EllesmereUI's window still comes
  first; `/amac options blizzard` opens the game's).

## 1.4.0 - 2026-11-21

### Changed
- **Bandage**: when you've picked Cannibalize or Rapid Regeneration and it's on cooldown, the
  button switches to your best bandage, then back to the spell as soon as it's ready. In
  combat the switch waits until combat ends (the game doesn't let addons change macros
  during combat).
- **Bandage**: while you have Recently Bandaged, a small icon of it sits in the button's
  top-left corner (half above the button, the seconds left on it), so you can see when you can bandage again.
  Cannibalize or Rapid Regeneration on cooldown shows the same way in the top-right corner.
- The cooldown countdown on a bar button holding an AutoMacros macro now counts plain seconds
  from 99 down instead of showing "1:29"; longer cooldowns show as before until they get there.
- **Restore Health** (Warlocks): while you carry no Healthstone and the button would create
  one, it flashes. When the button does something other than use a Healthstone, the Healthstone's
  cooldown shows as a small icon in its top-right corner; on the Healthstone itself the button
  shows the cooldown as usual.
- Popout settings: **Mini cooldowns** switches these small icons off (on by default), and
  Per-Button Overrides can set it for Bandage and Restore Health on their own.

## 1.3.0 - 2026-11-11

### Added
- **Summon Demon** button for Warlocks (Class group): summons your demon. The popout lists
  every demon you know (Imp, Voidwalker, Succubus, Felhunter, and Felguard and Infernal where
  the game has them); click one to summon it and make it the button's demon. Turns itself on
  once you know a summon.
- **Aspects** button for Hunters (Class group): casts your aspect. The popout lists every
  aspect you know, at its best rank; click one to cast it and make it the button's aspect.
  Turns itself on once you know an aspect. While an aspect is on, the button shows that aspect's
  own icon with the game's "active" icon over it at half strength, so you can tell which it is.
- **Raid Marker** button (new Group group). The bar button is always Skull: left-click puts
  it on your target, right-click places it on the ground as a world marker (on game versions
  that have them). Its popout has all eight raid icons and Clear with the same left- and
  right-click, and, on game versions that have pings, Attack, Warning, Assist and On My Way:
  left-click pings your target (or the ground under the mouse without one), right-click and
  then a click on the ground pings that spot (right-click again to cancel). Works in combat.
- The **Bandage** button also lists the Troll racial Rapid Regeneration for Trolls who have
  it, after your bandages (like Cannibalize for Undead).

### Changed
- Highlight settings show only what applies: nothing else while **Highlight empty buttons**
  is off, and **Pulse time** only while it pulses. Reordered: Texture, Color, Thickness, then Pulse.
- Popout settings: **Show with** (None, Shift, Control, Alt) makes popouts open on hover only
  while that key is held. **Hover** color moved up to Global Behavior, and each button can have
  its own under Per-Button Overrides ("Global" uses the global one).
- The Popout settings page on EllesmereUI's window is laid out like its own pages: the
  preview on top and every setting in even, full-width two-column rows, with no cut-off labels.
- A small **pin button** at the end of every popout pins it open: it stays open while you
  click its items, move the mouse away or click in the world, so you can use several things
  in a row (works in combat too). It stays open until you click the pin again to unpin it.
  **Ctrl+click** on an item pins it too; the pin takes the Selected border color while pinned.
  Drag the pin to move a popout anywhere; it is pinned where you let go. In combat it can't
  follow the mouse: drag the pin, then click where the popout should go.
- **Explosives** also takes items that steal life from an enemy, such as Faintly Glowing Skull.
- The **Quest Item** button also lists items that begin a quest ("This Item Begins a
  Quest"); click to start the quest.

### Fixed
- Changing a color setting's mode (Default, Class, Custom, ...) resets its opacity to full,
  instead of keeping an opacity you lowered for another mode.
- The **Professions** button showed the wrong icon for a profession on WoW Forever (Alchemy).

## 1.2.0 - 2026-11-08

### Added
- **Fishing** button (Utility group). Click it to put your fishing pole on; click it again to
  put back the weapons you were wearing (main hand and off hand). Works in combat too.
- The Fishing popout lists your fishing poles (pick which one the button uses), your lures
  (click one to put it on the pole you're holding) and other fishing items such as WoW
  Forever's Shiny Silver Coin (click to use it).
- **Trinket 1** and **Trinket 2** buttons (new Gear group): click to use the trinket worn in
  that slot. The popout lists every trinket you carry; click one to wear it in that slot
  (out of combat: the game doesn't allow trinket swaps in combat).
- **Weapon Swap** button (Gear group): switches between your two-hander and your one-hander
  with a shield or off-hand item, in combat too. It learns both sets from what you wear: put
  each set on once. Its popout lists your two-handers and shields / off hands to wear.

### Changed
- Automatic popout direction now avoids other action buttons: a popout opens the first way
  that is clear of your other bars and fits on screen (sideways first on vertical bars, up
  or down first on horizontal ones), so bars away from the screen's edge work too.
- A popout direction you set by hand goes back to Automatic when you move that button from
  a vertical action bar to a horizontal one, or the other way round. A chat message says so.

## 1.1.1 - 2026-11-07

### Fixed
- **Openable Items** didn't find Small Barnacled Clams (and likely other clams, crates
  and boxes) on WoW Forever. It now picks up anything your bags say holds loot, as well
  as items whose tooltip says `<Right Click to Open>`.

## 1.1.0 - 2026-11-07 (not yet tested in game)

### Added
- **Openable Items** button (Utility group): clams, fishing crates and boxes, and anything
  else with `<Right Click to Open>`. Click it to open one; the popout lists what you carry.
- Locked boxes only show up when you can open them:
  - Rogues pick the lock with Pick Lock when their Lockpicking skill is high enough.
  - Otherwise the cheapest skeleton key (Blacksmithing) that opens that box is used.
  - Boxes someone has already unlocked for you work like any other openable item.

## 1.0.0 - 2026-11-06

The first stable release of AutoMacros. It's the same addon as 0.140.0, now out of beta:
consumable and teleport macros that keep themselves up to date, for any action bar, with
a popout to pick what each button uses.

## 0.140.0 - 2026-11-02 (not yet tested in game)

### Changed
- Popout page, Per-Button Overrides: **Item size** and **Item spacing** are sliders. They
  show the button's own value, or the global one until you move them. **Use global size
  and spacing** puts the picked button back on the global settings.
- Popout page demo: pick one of your buttons under Per-Button Overrides and the demo
  shows that button's popout as it is now (its items, counts and the one in use), at
  its own size and spacing. The Button choice starts on **Example**, the made-up popout
  shown before, and the override settings appear once a button is picked.

## 0.139.0 - 2026-11-01 (not yet tested in game)

### Added
- **Combine class-related buffs into one button** (Buttons page, per character): one Buffs
  button takes the place of the separate buff buttons. Its switch is the Buffs button's
  on/off; switching it off brings the separate buttons back.
  - **Buff types** picks what it takes: Agility, Intellect, Spirit, Stamina, Strength,
    Armor, Resistance, Haste, Spell Power, Other. It's a dropdown of checkboxes, on
    EllesmereUI's page too.
  - Your class's stats start ticked (Mage, Warlock, Priest: Intellect, Spirit, Stamina;
    Warrior, Rogue: Strength, Agility, Stamina; Hunter: Agility, Intellect, Stamina;
    Paladin, Shaman, Druid: all five). Armor, Resistance, Haste and Other start ticked
    for everyone, Spell Power for casters.
- **Spell Power** and **Haste Buff** buttons, for items that raise spell damage or
  healing, or attack or casting speed. They used to go on Other Buffs.
- **Utility Buff** button (Utility group), for:
  - movement: Swiftness Potion and other run, swim or mount speed;
  - immunity: Free Action Potion;
  - escapes and the rest: invisibility, water breathing and walking, slow fall, and
    elixirs that show the location of undead or demons.
  - It is never part of the combined Buffs button.
- **Enemy Debuff** button, for items you use on an enemy:
  - nets and Really Sticky Glue;
  - Bag of Marbles, Energized Sparkplug and Wail of the Banshee;
  - Magic Dust and Slumber Sand;
  - Glowing Wax Stick, Crystal Yield, Discombobulator Ray and Severed Voodoo Claw.
- Items you already carry are sorted onto the new buttons by themselves after `/reload`.
- **Per-button "Clicking an item"**: set it on the Popout page under Per-Button Overrides,
  or Shift+right-click a button's icon on the Buttons page. The icon's tooltip shows it.
- The General page shows which AutoMacros version is running, under About.

### Changed
- **Cooking ingredients**: if you know Cooking, raw fish stays off the Food, Water, Food &
  Drink and Buff Food buttons, even before you've learned its recipe, so you can cook it
  later instead of eating it (Raw Winter Squid included, which the game files as plain
  food). The same goes for anything a recipe you know still gives
  skill for. A fish comes back as food once every recipe you know for it has turned gray.
  The addon reads your recipes each time you open the Cooking window.
- **Buttons page**:
  - The Buffs section is now **Buffs and Debuffs**.
  - A line at its bottom says what Other takes: buffs that fit none of the above, such
    as attack power, regeneration or crit.
- **Popout page**:
  - The top section is **Global Behavior**, followed by the indicator and item settings
    that apply to every popout.
  - At the bottom, **Per-Button Overrides**: pick a button, then set its popout's
    direction, what clicking an item does, its item size and its item spacing. "Global"
    follows the settings above. Its own size works in combat too.
- **Use only** popouts no longer mark an item as selected, since clicking never changes
  the button's item there.
- **General page**:
  - The two chat toggles are one **Chat messages** dropdown: All, Only info messages,
    Only empty-button messages, None.
  - **Out of food or water** chooses between using Food & Drink and leaving the button
    empty.

## 0.138.0 - 2026-11-01

### Added
- Mages: the Water and Food buttons' tooltips end with "Right-click: Conjure Water" (or
  Conjure Food / Conjure Refreshment), so you can see that right-click conjures more.

## 0.137.1 - 2026-11-01

### Fixed
- `/amac` now opens the Buttons page in EllesmereUI's settings too, not its first page.

## 0.137.0 - 2026-11-01

### Changed
- `/amac` on its own now opens the settings at the Buttons page. What it used to do (update
  now and print what each macro is using) is now `/amac update`.

## 0.136.0 - 2026-11-01

### Added
- A **Food & Drink** button for food that restores both health and mana while you sit
  (Enriched Manna Biscuit and the like). It is always its own button.
- When you run out of food, the Food button uses a Food & Drink item instead, and the Water
  button does the same when you run out of water. Otherwise Food & Drink items never show
  on Food or Water. Switch this off in General > Food and water, or with `/amac fallback`.

### Changed
- Food and Water now hold only food-only and drink-only items. Items are sorted again once
  after updating (items you put on a button by hand stay where you put them; one you had
  put on both Food and Water now counts as Food & Drink).

## 0.135.1 - 2026-11-01 (not yet tested in game)

### Fixed
- Retail: a Lua error ("attempted to index a table that cannot be indexed with secret
  keys") when hovering action buttons, mostly in combat. Retail now hides some tooltip and
  action button text from addons, and AutoMacros tried to read it. It now skips anything
  it isn't allowed to read, and its tooltip tidy-up can no longer cause an error at all.

## 0.135.0 - 2026-10-31

### Added
- Mages: right-click the Water or Food button to conjure more (your highest rank of Conjure
  Water / Conjure Food), whatever you carry. Left-click still drinks or eats as before.

## 0.134.0 - 2026-10-31

### Changed
- The spell that makes a button's items is always in its popout when you know it, at the
  end: Conjure Water on Water, Conjure Food on Food, Conjure Mana Gem on Restore Mana,
  Create Healthstone on Restore Health. Only your highest rank is shown, and it always
  casts your highest rank. Pick it to make the button cast it even while you carry some.

## 0.133.0 - 2026-10-31

### Added
- Mages: when you carry no conjured water, the Water button casts Conjure Water (your best
  rank); Shift-click drinks the water you picked from what you do carry. The Food button
  does the same with Conjure Food. On MoP Classic and retail both use Conjure Refreshment.
- Conjured water and food come first on those buttons and in their popouts, best rank
  first, so you drink your free water before what you bought.

## 0.132.0 - 2026-10-29

### Changed
- EllesmereUI settings, General > Item learning now looks like EllesmereUI's Patch Notes:
  each button's name in white with its learned items in gray below it, on the page itself
  (no box or scroll bar of its own). A "Copy list" button opens the full list in a small
  window to copy out of the game with Ctrl+C.
- Blizzard's settings page keeps the copyable list as before.

## 0.131.4 - 2026-10-29 (not yet tested in game)

### Fixed
- EllesmereUI settings, General > Item learning: the list now has EllesmereUI's own thin
  scroll bar inside it (with its smooth scrolling) instead of Blizzard's.

## 0.131.3 - 2026-10-29

### Fixed
- EllesmereUI settings, General > Item learning: the list uses EllesmereUI's scroll bar,
  panel and font, and the text has room around it so the top line isn't cut off.
- The list has a little more space between lines on every settings page.

## 0.131.2 - 2026-10-29

### Fixed
- EllesmereUI settings: your own buttons' rows now line up with the settings above them,
  on both the left (on/off box) and the right (Delete).

## 0.131.1 - 2026-10-29

### Fixed
- EllesmereUI settings: deleting one of your own buttons left its row on the page, and a new
  button didn't show up there until you changed pages. The page now updates right away.
- EllesmereUI settings: your own buttons' on/off box, name box and Delete button now look
  like the rest of EllesmereUI.
- The picker uses EllesmereUI's look (window, buttons, scroll bar, accent color for the
  chosen tab) when EllesmereUI styling is on, and closes when EllesmereUI's window closes.

## 0.131.0 - 2026-10-29

### Changed
- Making your own buttons no longer closes the settings or needs the spellbook. Clicking a +
  opens a picker over the settings: what the button holds so far, then a Bags tab (every item
  you carry) and a Spells tab (every spell you can cast, highest rank only). Click one to add
  it; ones already on the button are grayed out. You can still drag things onto its +.
  Closing the settings closes the picker too.

## 0.130.0 - 2026-10-29 (not yet tested in game)

### Fixed
- You couldn't add anything to your own buttons: the game won't open your bags or spellbook
  while the settings are open, so there was nothing to drag onto the +. Now clicking a + (the
  new-button one or a button's add slot) with nothing on your cursor closes the settings,
  opens your bags and shows a small window to drop items and spells on. It has Bags and
  Spellbook buttons, shows what the button holds (right-click one to take it out), and
  "Back to settings" returns you to the Buttons page.

## 0.129.0 - 2026-10-27

### Added
- AutoMacros has its own icon in the in-game AddOn List (the action button with the
  potion popout from the logo) instead of the red question mark.

## 0.128.1 - 2026-10-27 (not yet tested in game)

### Fixed
- A color setting left on "EllesmereUI accent" showed a blank dropdown once EllesmereUI was
  turned off. It now reads Default (which is what it draws), and goes back to the accent
  color if EllesmereUI is turned on again.
## 0.128.0 - 2026-10-27 (not yet tested in game)

### Changed
- General > Item learning is now a scrollable list of every learned item and which button it
  went to. Click it to select everything, then Ctrl+C to copy it out of the game.
- Notes on the settings pages line up with the other settings.
- EllesmereUI settings, Popout page: the demo popout is in a column on the right, like on
  Blizzard's settings page.
## 0.127.2 - 2026-10-27 (soft glow checked on retail)

### Fixed
- Retail, Soft glow: back to the soft red glow from 0.123.0 (no more white), now with the
  button's frame drawn over it so the border always shows.

## 0.127.1 - 2026-10-27 (still white on retail)

### Fixed
- Retail, Soft glow: the fill was still white and ignored the opacity setting.

## 0.127.0 - 2026-10-27 (fill still white on retail)

### Changed
- Retail, Soft glow: our own glow only, drawn behind the button's frame so the frame always
  shows. Thickness 1 to 5 fills from the edges up to the whole icon, as on the other games.

## 0.126.1 - 2026-10-27 (not yet tested in game)

### Fixed
- Retail, Soft glow: the fill showed as flat white bars instead of a soft fade in your
  highlight color.

## 0.126.0 - 2026-10-27 (fill broken on retail, see 0.126.1)

### Changed
- Retail, Soft glow: Blizzard's own button glow at Thickness 1; higher thickness adds a fill
  that grows inward from the frame, up to the whole icon at 5. The button's grey frame is
  never covered.

## 0.125.0 - 2026-10-27 (not yet tested in game)

### Changed
- Retail, Soft glow: exactly Blizzard's own button glow, in your highlight color, inside the
  button's grey frame. Thickness now sets how strong it is (1 = as strong as Blizzard's).

## 0.124.0 - 2026-10-27 (not yet tested in game)

### Changed
- Retail, Soft glow: now Blizzard's own button glow (the one you see on hover), in your
  highlight color, and it never covers the button's frame. Thickness 1 is that glow alone;
  2 to 5 add a fill inside the icon, up to the whole icon at 5.

## 0.123.2 - 2026-10-27 (not yet tested in game)

### Fixed
- Retail: 0.123.1's soft glow only covered a small square of the button.

## 0.123.1 - 2026-10-27 (broken on retail, see 0.123.2)

### Fixed
- Retail: the soft glow sat a pixel short of the button's frame on the right and bottom.
  It now covers the same area as Blizzard's own button highlights.

## 0.123.0 - 2026-10-27 (not yet tested in game)

### Changed
- Highlight, Soft glow: Thickness now goes evenly from a thin glow at 1 to filling the whole
  button at 5, and looks the same on every game version (retail's used to be a ring).

## 0.122.0 - 2026-10-27 (not yet tested in game)

### Fixed
- Retail: raw fish go on Food again (not Restore Health), wizard oils on Weapon Buff (not
  Intellect), grenades and rockets on Explosives, and water breathing / water walking
  elixirs on Other Buffs.
- Drinks that raise one stat and lower another ("increases Strength, decreases Intellect")
  only count for the stat they raise.
- Items are sorted again once after updating, so these fixes apply to what you already carry.

## 0.121.2 - 2026-10-27 (not yet tested in game)

### Changed
- The game folders are back in one Games folder, and retail's is now called Mainline.

## 0.121.1 - 2026-10-27 (not yet tested in game)

### Changed
- The game folders (Forever, ClassicEra, TBC, Mists, Retail) sit directly in the
  AutoMacros folder now.

## 0.121.0 - 2026-10-27 (not yet tested in game)

### Changed
- Each game version (Forever, Classic Era, TBC Anniversary, MoP Classic, retail) now has
  its own folder for what is specific to it, such as which teleports, portals, profession
  and tracking spells exist there. Nothing should look or work differently.

## 0.120.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Tracking button: the tracking you have on is always the button's own, and is marked in
  its popout, however you switched it (the popout, the minimap, the spellbook). In combat
  the button on your bar catches up when combat ends.

## 0.119.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- **Tracking** button (Utility): every tracking spell you know, Find Herbs, Find Minerals,
  Find Treasure (Dwarf), Sense Undead (Paladin), Sense Demons (Warlock), Track Humanoids
  (Druid, in Cat Form) and all the Hunter tracks. Click one in its popout to switch to it.
  Switches itself on once you know one.

## 0.118.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- **Professions** button (Utility): every profession window you know, First Aid, Cooking,
  Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring,
  Jewelcrafting, Inscription, plus Smelting for Mining and Poisons for rogues. Hover it
  and click one to open its window. It follows your ranks (Apprentice to Grand Master)
  and switches itself on once you know a profession.

## 0.117.2 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- Classic: on the Buttons page, a button with items that isn't on any bar didn't glow.

## 0.117.1 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- `/amac options` (or the welcome window's Open settings) in combat caused an "action
  blocked" error: the game's settings window can't be opened by an addon in combat. It
  now says so and opens when combat ends.

## 0.117.0 - 2026-10-26 (tested in Classic Era)

### Added
- Clicking an item in a popout uses it, in combat too. Popout page > Behaviour >
  "Clicking an item": **Use and set** (use it and make it the button's item, the default),
  **Set only** (as before), **Use only** (use it, the button keeps its item). Gear that has
  to be worn first (teleport rings, cloaks) is still put on by the click.

### Changed
- In combat a popout shows what you had when combat began; a new pick reaches the button
  on your bar when combat ends.
- The popout closes when the mouse leaves it (or out of combat on a click elsewhere), no
  longer with Escape. The tab on a button is only a sign now: hover the button itself.

## 0.116.1 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- Buttons page: no more "A" on icons whose popout direction is Automatic; the tab and the
  tooltip already say which way it opens.

## 0.116.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Buttons page: the checkboxes are four to a row; a button that is off shows how many are
  available as a green "(3)".

## 0.115.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Popout direction is set on the Buttons page now: right-click a button's icon to go
  through Automatic, Up, Right, Down and Left. A tab on the icon's edge shows which way it
  opens (for a button on your bars, the way it really opens there); an "A" marks Automatic.

### Removed
- The Direction section on the Popout page.

## 0.114.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Popout page: the Direction list is two columns, and says that only buttons that are on
  are listed.

## 0.113.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- A welcome window the first time a new character logs in: what AutoMacros does, the
  buttons it has set up for you (drag them onto your bars), a checkbox for every button,
  and a way to the settings. `/amac welcome` shows it again. Characters that already used
  AutoMacros don't get it.

## 0.112.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Your own buttons can hold items and spells together, in the order you add them. The
  button uses the first one you have (or know), unless you pick another in its popout.
- Rearrange them under Custom on the Buttons page: click an icon, then click where it
  should go.

## 0.111.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Opening AutoMacros' settings now shows the General page; Buttons is a page of its own
  under AutoMacros, like Highlight and Popout.

## 0.110.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Your own buttons live on the main AutoMacros settings page now; the Custom page is gone.
  Make one by dropping an item or spell on the **+** at the end of the icon row (hover it to
  see how). Drop more onto your button's icon to add them.
- The Custom section at the bottom of that page lists your buttons: turn them on or off,
  rename them, take items out or delete them.

## 0.109.2 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- Clearer help text under the button icons on the settings page.

## 0.109.1 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- The Popout page's Direction note is short and clear now.

## 0.109.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- The settings page lists the buttons in each group (Recovery, Buffs, ...) in alphabetical
  order.

## 0.108.4 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- Goblin Dragon Gun and Steel Weapon Chain no longer land on Weapon Buff.
- Mechanical Repair Kit (heals a mechanical pet) no longer lands on Restore Health.
- Frozen Rune and Engineering's Flame / Ice Deflectors go on Resistance.

## 0.108.3 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- Classic Era: Anti-Venom (filed as a reagent) now goes on Debuff Cure.
- Classic Era: sharpening stones, weightstones and wizard / mana oils (filed as trade goods)
  now go on Weapon Buff.
- Classic Era: Mana Agate and the other mana gems were still skipped; they go on Restore Mana.
- The rules test also lists reagents and trade goods with a "Use:" line that fit no button.

## 0.108.2 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- Usable items Classic files as armor (Mana Agate) were skipped.
- Cleansing Water, Moist Towelette and the like now go on Debuff Cure; quest items that
  "cure" something (a sick animal, a brazier) go on Quest Item instead.
- Utility potions go on Other Buffs: invisibility, invulnerability, water breathing, water
  walking, detect undead / demons.
- Rogue poisons that coat "a sword or dagger" go on Weapon Buff, not Explosive.
- Plain reagents in your bags are no longer checked again and again each session.

## 0.108.1 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- Permanent enchants and armor kits ("Permanently enchant ...", "Permanently adds ...") no
  longer land on buff, Restore Mana or Explosive buttons.
- Quest food you sit to eat (Clara's Fresh Apple) goes on Food, not Restore Health.
- Troll's Blood and Mageblood Potions (health or mana regenerated over an hour) go on Other
  Buffs; Greater Dreamless Sleep Potion on Restore Health and Mana.
- `/amac test` now records which AutoMacros version ran it, and splits items without data
  into "never answered" and "no Use: text".

## 0.108.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- **Quest Item** button (Utility): the quest items you use to do a quest ("Use: Place the
  totem at ..."). Quest items that heal or buff you stay on those buttons.

## 0.107.1 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- `/amac test` asked the server for items too fast and got almost no answers. It now keeps
  at most 50 questions out at once, asks again after 10 seconds without an answer (3 tries),
  and so goes at the server's own pace.

## 0.107.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- `/amac test` waits for the server's answer for each item instead of retrying in rounds:
  items are sorted as their data arrives, items the server says do not exist are set aside
  at once, and it finishes when everything is answered.
- Gear is only looked at when it could teleport you (rings, trinkets, cloaks, necklaces,
  tabards), in the test and when learning: far fewer items to read.

## 0.106.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- A **Custom** settings page (under AutoMacros) to make your own buttons: drag an item from
  your bags or a spell from your spellbook onto the + to start a new button, named after it.
  Each button lists its items or spells: drag more onto its +, right-click one to take it
  out, type a new name and press Enter to rename it (its macro stays on your bars), or
  Delete it (its macro goes too). Your buttons also appear on the AutoMacros page straight
  away.

## 0.105.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- `/amac test` shows a progress window: a bar, what it is doing (finding items, asking the
  server, sorting) with a count, and a Stop button that turns into Close with a summary when
  it is done. Drag it anywhere.

## 0.104.2 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- Choosing the **Class** color mode caused an error ("unable to find mixin or metatable
  (ColorMixin)") since 0.102.0.

## 0.104.1 - 2026-10-26 (pre-release, tested in Classic Era)

### Fixed
- Soft glow highlight: at higher thickness it shrank into a hard-edged box inside the button
  instead of glowing in from the edge. On square buttons (Classic) it now fades in from the
  button's edge, thickness setting how far; on retail's buttons the glow stays on the edge
  and grows inward in the button's shape.

## 0.104.0 - 2026-10-26 (pre-release, not yet tested in game)

### Fixed
- Classic Era: food and drink went on Restore Health, buff food too, and bandages on the
  Explosive button. Classic Era files nearly every consumable simply as "Consumable", so
  food, drink, buff food, bandages, flasks and rage potions are now recognised by their
  tooltip ("Must remain seated while eating", "well fed", "Heals 301 damage over 7 sec.",
  "one flask at a time"). Restore Health and Mana only take things that work at once.
  Everything is sorted again once.

## 0.103.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- `/amac test`: checks the item sorting rules against every item in the game (all of vanilla
  by default, or `/amac test <first ID> <last ID>`), using your client's own item data. It
  changes nothing; the result is saved for checking after a `/reload`. `/amac test stop`
  stops it.

## 0.102.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- The addon's code is split into several files instead of one big one. Nothing changes in
  game. If you install by hand, copy the whole AutoMacros folder (and delete the old
  AutoMacros.lua if it is still there; the new files no longer use it).

## 0.101.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- General > **Chat**: "Show info messages" (what the addon tells you by itself: items learned,
  buttons turned on, macros removed) and "Show the empty-button message" (the "No water in
  inventory." line when you click an empty button). Both on by default. Replies to /amac
  commands and problems you need to fix (macro slots full, ...) always show.

## 0.100.0 - 2026-10-26 (pre-release)

### Changed
- The icon tooltip says where the available ones come from: "1 available in bags",
  "3 available as spells", "4 available: 1 in bags, 3 spells", "3 available: 1 in bags,
  1 to create, 1 to craft".
- Cannibalize counts as available on the Bandage button for Undead characters.

## 0.99.0 - 2026-10-26 (pre-release, tested in retail)

### Changed
- On the settings page, a switched-off button now shows how many are **available**, not just
  carried: "(3 available)" and the green number on its icon. It also counts a healthstone or
  mana gem your class can make, and anything your professions can make right now (you know the
  recipe and carry every reagent), such as First Aid's bandages and healing potions.
- The addon learns your recipes when you open a profession window, so open each profession
  once for its recipes to count.

## 0.98.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- Anti-Venom, Disease Cure and Bleed Cure are one **Debuff Cure** button (Cure on the settings
  page). It takes anything that cures or removes poison, disease, bleeding, curses, magic,
  stuns or snares. It is on if any of the three was, and the Anti-Venom macro stays on your
  bars (renamed).

## 0.97.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- **Disease Cure** and **Bleed Cure** buttons (Recovery), next to Anti-Venom. Anything that
  cures or removes poison, disease or bleeding goes on each button it fits: Jungle Remedy,
  Purification and Restorative Potions on both Anti-Venom and Disease Cure, and on WoW Forever
  First Aid's Simple Poultice (disease) and Woolen Tourniquet (bleeds).
- Quest rewards and miscellaneous items now count for every helpful button they fit: health
  and mana, cures, stat buffs, Armor, Resistance and Other Buffs.

### Changed
- Fishing lures no longer count as Other Buffs.

## 0.96.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- Undead: Cannibalize is on the Bandage button, after your bandages (used when you have none).

### Changed
- Shorter names on the settings page, where the section already says what they are: Health,
  Mana and Rage under Recovery; Agility, Intellect, Stamina, Strength, Spirit, Armor, Other
  and Weapon under Buffs. The macros on your bars keep their full names.

## 0.95.0 - 2026-10-26 (pre-release, not yet tested in game)

### Changed
- **Restore Health** (was Health Potion) and **Restore Mana** (was Mana Potion) take anything
  that restores health or mana: potions, healthstones, mana gems, Demonic and Dark Runes,
  Whipper Root Tuber, Night Dragon's Breath. Rejuvenation Potions are on both.
- Healthstones and mana gems come first. A Warlock or Mage who can make one but carries none
  makes one with a click (Create Healthstone / Conjure Mana gem); Shift+click then uses the
  best of what you do carry.
- The separate Healthstone button is gone: Restore Health is on for a character if either
  button was. Your Health Potion and Mana Potion macros stay on your bars (renamed); the old
  Healthstone macro is removed.

## 0.94.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- The icons at the top of the AutoMacros settings page glow, like spells in the spellbook that
  are missing from your action bars, when you carry items for that button but it is on none of
  your bars. Its tooltip says so too. The glow goes away as soon as you drag it onto a bar.

## 0.93.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- **Resistance** button: the Fire, Frost, Nature, Shadow, Arcane and Holy Protection Potions
  and anything else that raises a resistance (e.g. Gift of Arthas).

### Changed
- The Protection button is now **Armor Buff**: Scroll of Protection, Elixirs of Defense and
  anything else that raises Armor or Defense. Its settings and macro carry over.

## 0.92.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- One button per buff, whatever gives it: **Agility, Intellect, Stamina, Strength and Spirit
  Buff** take elixirs, scrolls, potions, Juju, E'ko and quest rewards like the Blasted Lands
  R.O.I.D.S., Ground Scorpok Assay, Lung Juice Cocktail, Cerebral Cortex Compound and Gizzard
  Gum. The popout lists them all, best first.
- **Protection**: Scroll of Protection, Elixirs of Defense and the Fire, Frost, Nature, Shadow,
  Arcane and Holy Protection Potions.
- **Other Buffs**: anything else that raises something for a while (attack power, spell damage,
  crit, speed, ...), e.g. Winterfall Firewater, Swiftness Potion, Juju Might.

### Changed
- The separate Scroll and Elixir buttons for each stat are replaced by the buff buttons. Your
  choices carry over: a buff button is on if its scroll or elixir button was. The elixir
  buttons' macros stay on your bars as the new buttons (renamed); the scroll buttons' macros
  are removed.
- Flask, Buff Food and Weapon Buff stay separate buttons.

## 0.91.0 - 2026-10-26 (pre-release, tested in retail)

### Changed
- The Popout page's Direction list shows only the buttons you have switched on. It updates
  when you switch buttons on or off.

## 0.90.0 - 2026-10-26 (pre-release, tested in retail)

### Added
- Popouts open in any direction. On Automatic (the default) each button works it out from
  where it is: to the right on a bar down the left side of the screen, to the left on the right
  side, up from a bar at the bottom and down from one at the top. The indicator moves to the
  side the popout opens from.
- Popout settings page: a Direction for each button (Automatic, Up, Down, Left, Right).

### Changed
- "Flyout" is now called **popout** everywhere: the settings page, its options and
  `/amac popout` (`/amac flyout` still works).

## 0.89.3 - 2026-10-26 (pre-release, tested in retail)

### Fixed
- A button could still open another button's flyout (hovering Bandage showed your water), get
  its highlight or its empty tooltip. Buttons on your bars are now recognised by their macro's
  name.

## 0.89.2 - 2026-10-26 (pre-release)

### Fixed
- Macros are matched by name after one is created, renamed or deleted (the game keeps them in
  name order, so the others move).

## 0.89.1 - 2026-10-26 (pre-release, tested in retail)

### Fixed
- Stat scrolls (Scroll of Stamina, Intellect, ...) were not recognised on retail.
- Fortitude elixirs (which raise maximum health) now go on the Stamina Elixir button.

## 0.89.0 - 2026-10-26 (pre-release, tested in retail)

### Added
- The Buttons settings page shows which switched-off buttons you could use: a green number on
  the icon and "(3 in bags)" next to the checkbox when you carry matching items. It updates as
  your bags change.

### Changed
- Which buttons are on or off is now saved per character. Your current choices are copied to
  each of your characters once, then each can be changed on its own.
- Turning off a button whose macro is shared by all characters (everything except Healthstone,
  Comprehend and Portals) no longer deletes the macro while another character still uses it.
- A new character only gets buttons switched on for what it carries, not for macros your other
  characters made.

## 0.88.2 - 2026-10-26 (pre-release)

### Fixed
- Buff food was sorted again every session instead of being remembered.

## 0.88.1 - 2026-10-26 (pre-release, tested in retail)

### Fixed
- Some items (your Hearthstone, several drinks and breads) were checked before the game had
  loaded their "Use:" text and were wrongly remembered as fitting no button. The addon now
  waits for that text and looks again a second later. Items affected are sorted again.

## 0.88.0 - 2026-10-26 (pre-release, not yet tested in game)

### Added
- Loads on Classic Era (including Hardcore and Season of Discovery), TBC Anniversary, Mists
  of Pandaria Classic and retail (Midnight), as well as WoW Forever.
- Hearth/Teleport button: Dreamwalk, Death Gate, Zen Pilgrimage and the mage teleports of
  every expansion. Portals button: the mage portals of every expansion. Only spells your
  character knows are shown.
- Healthstone button: Master Healthstones (TBC) and the Demonic Healthstone (retail).

## 0.87.0 - 2026-10-25 (pre-release, not yet tested in game)

### Changed
- No more built-in item lists. Every item you carry is sorted by what the game says about it
  (item type and its "Use:" text) the first time it is in your bags, and the result is saved,
  so it is never looked at again unless Blizzard changes the item. New items, including ones
  added to WoW Forever later, work without an addon update.
- Item learning is always on, as the buttons now depend on it.

### Removed
- `/amac audit` and `/amac learn on/off`, and the "Learn new items automatically" option.
  Use `/amac assign` and `/amac unassign` if an item ends up on the wrong button.

## 0.86.0 - 2026-10-25 (pre-release, not yet tested in game)

### Added
- Anti-venoms are now recognised automatically (any item whose "Use:" line cures poison).
- `/amac audit` also saves what the game says about each item it could not sort (item type
  and "Use:" text), so the automatic sorting can be improved from real data.

### Changed
- The built-in item lists now hold original (vanilla) items only. Items from Burning Crusade
  onward and Season of Discovery were removed, which makes the addon lighter. The
  Hearth/Teleport button no longer lists later-expansion teleport items or spells (Death Gate,
  Zen Pilgrimage, Exodar/Silvermoon/Shattrath teleports).
- Items the automatic sorting had already checked are checked once more with the new rules.

## 0.85.0 - 2026-10-25 (pre-release, not yet tested in game)

First public release.

### Added
- `/amac audit`: checks every item on the built-in item lists against the automatic item
  learning and reports, per list, how many items learning sorts correctly. The details are
  saved after a `/reload`. This shows which built-in lists learning can replace, to make the
  addon lighter in future versions.

### Changed
- Item learning sorts each item only once and remembers it. Once per session, the first time
  an item is in your bags, it checks whether Blizzard has changed the item's tooltip. Only then
  is the item sorted again, and you are only told if its button changed. Items you sorted
  yourself (`/amac assign`, `/amac unassign`) are never touched.
- The action bar check is much lighter. It used to compare every action button once a second;
  now it only runs while something is on your cursor and for 3 seconds after you drop it.

### Features so far
- Draggable macros for Healthstones, health and mana potions, food, water, bandages,
  anti-venom, stat scrolls and elixirs, rage potions, buff food, flasks, weapon stones and
  oils, explosives, Hearthstone/teleports, mage portals and Comprehend scrolls, plus your own
  custom buttons (`/amac custom`).
- Each macro uses the best item in your bags; a flyout on hover lets you pick another.
- Empty buttons show a placeholder icon and highlight, and tell you what is missing.
- New consumables are sorted into buttons automatically.
- Settings page in Esc > Options > AddOns > AutoMacros (and in EllesmereUI, if installed).
