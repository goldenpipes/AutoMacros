# AutoMacros reference

Details moved out of CLAUDE.md on 2026-12-21 (Lewis: keep it small, it loads every session).
Read the part you need when the topic comes up. History per version: docs/notes-history.md.

## Folders and the game copy
- Test clients: `_forever_\Interface\AddOns\AutoMacros` (Lewis plays there); also
  `_classic_beta_\Interface\AddOns\AutoMacros`. `tools\link_clients.bat` is out of date for `_forever_`.
- `_forever_` gets a plain copy, never a junction: the CurseForge app replaced the junction and
  deleted project files through it three times (2026-11-02). `tools\sync_forever.ps1` checks every
  file the .toc lists + the Media icon, removes a junction as a link only
  ([IO.Directory]::Delete(path, $false)), replaces the folder, copies and prints the version.
- Work in a local session on Lewis's PC (a cloud session can't run git.exe / gh). From a cloud
  session, ask for access to the project and game folders at the start.

## Code layout
- `Game.lua` sets `GAME` from the interface number: "forever" (16xxx), "classicera" (other < 20000),
  "tbc" (20000-49999, Wrath/Cata get TBC's lists), "mists" (50000-99999), "mainline" (>= 100000).
  `Games\<Game>\Lists.lua` each start `if GAME ~= "<game>" then return end` and hold TRAVEL_SPELLS,
  PROFESSION_SPELLS, TRACKING_SPELLS, PORTAL_SPELLS, HS_RANK, CREATE_HS, MANA_GEM_RANK, CONJURE_GEM,
  LISTED_ITEMS, QUEST_ITEMS. Core keeps HEARTHSTONE and builds MADE from them. No per-game .toc files
  (Forever's suffix is unknown).
- Files in load order: Game, Games\*\Lists, Core (lists, saved data, style, colors, CATALOG, on/off,
  Print/Note/Fail, PixelSize), Macros (bag scan, choosing, macro text, Find/Apply/DeleteManaged), Art
  (BLIZZ_ART, button art, StyleGlow, StyleArrow), Bars (POPOUT direction, finding action buttons,
  highlight, empty tooltip), Learning (Classify, LearnNew), Update (AutoEnable, UpdateCore, Update),
  Popout (popout, indicators, labels, mini cooldown marks), Widgets, Options (Buttons page,
  availability, recipes, previews), OptionsPages (PAGES, BuildPage, AddOns panel), Custom, Welcome,
  EllesmereUI, DaylightUI, Companion, Events (Schedule, bar watcher, migrations, Init, events, /amac).
- Names resolve when code runs; only load-time code needs earlier files (CATALOG uses TRAVEL_SPELLS).
- Game functions returning an object look its mixin up in the caller's environment without the _G
  fallback (C_ClassColor.GetClassColor -> "unable to find mixin (ColorMixin)"). Core copies every
  `*Mixin` from _G into ns at load; a mixin from a load-on-demand addon must be copied too.
- Reach the addon's table from a /run: `getfenv(SlashCmdList.AUTOMACROS)`.

## Gotchas in detail
- Tooltips: never Show or ClearLines inside a TooltipDataProcessor post-call (DaylightUI blinks);
  change a one-line tooltip in place. Read item text from C_TooltipInfo, never a shown tooltip
  (other addons rewrite those, e.g. DaylightUI's ShortenStats).
- Macros: retail keeps macros sorted by name, so create / rename / delete moves others' indexes;
  never trust a saved index without the name. GetActionInfo's macro number is not the GetMacroInfo
  index: match bar buttons by GetActionText. On disk: `WTF\Account\<acct>\<realm>\<char>\macros-cache.txt`.
- Defaults: `type(x) == "table" and x[key]` gives false, not nil, when nothing is saved, so a
  default never applies (bit SkipOnBars and MiniCooldownsOn).
- Updates: bag-only updates are skipped when the bags look the same, so a button that depends on
  stack counts must ask for a full update. Code that changes db.learned calls RebuildLearned or sets
  learnedStale.
- Learning: bump CLASSIFIER when the rules change. New English words in Classify need their stems in
  every `Locales\*.lua`. Items whose tooltip says nothing go in LISTED_ITEMS / QUEST_ITEMS by ID.
  Lewis's Shift+drop items are `how = "manual"` records in
  `_forever_\WTF\Account\<acct>\SavedVariables\AutoMacros.lua` (after a /reload).
- Art: never size from texture regions or a mask from the area it should clip; size a mask like the
  button's IconMask. On Classic check C_Texture.GetAtlasInfo before SetAtlas. Textures created on a
  retail action button itself drew white.
- Forever: SetRaidTarget and C_Ping.SendMacroPing are protected (use /tm and /ping macros); `/cwm`
  clears all only with the localized ALL word. Drag ends reach no secure handler.
- Other addons: DaylightUI's AGENTS.md allows reading to learn, never copying; EllesmereUI's
  PLUGINS_API.md / SKINNING_API.md are for plugin authors. Reading AutoBar's code is OK (2026-12-20).

## Looking things up
- Spell / item IDs per game: wago.tools (`/db2/SpellName/csv?build=`, ItemSparse; builds from
  `/api/builds`). Wowhead Forever XML (`/forever/item=<id>&xml`) one request at a time, 1.2 s apart
  (bursts get 403 / 202). Blizzard UI source:
  `gh api repos/Gethe/wow-ui-source/contents/<path> -H "Accept: application/vnd.github.raw"`.

## uiforever simulator (https://uiforever.com/app?flavor=forever)
- Drops HookScript hooks put on before SecureHandlerWrapScript; IsPlayerSpell is false for every
  spell while name lookups answer for every spell; cursor position unreliable; draws text a bit
  larger than the game.
- Setup "My Setup - Beven-Lightborn": WTF imported from `_forever_\WTF`, DaylightUI from its catalog,
  AutoMacros from Addons > Choose ZIP. A new import loads only with the sim's own /reload button.
- Scenario "Deck - Beven" (Game State > Scenario as JSON): player.equipment, inventory.bags,
  spellbook.skillLines, actions [{slot, type, id}] (macros by the sim's index). Bar contents live on
  the server; get them in game with a /run that saves GetActionInfo 1-180 into AutoMacrosDB. A saved
  empty layout overrides them: `/uif layout reset`. Fake cooldowns: `AMFakeCDs()` in its console.

## Browser pane
- Cookies are shared, so the CurseForge login survives restarts. The author site flashes a welcome
  popup and a 401 on load: wait ~5 s before deciding it is signed out.
