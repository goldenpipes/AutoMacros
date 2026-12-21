# AutoMacros

WoW addon that scans the player's bags and automatically creates/rewrites draggable macros
for consumables (Healthstone, potions, food, water, etc.) so they can live on any action bar,
replacing AutoBar's clunky dedicated bar. Includes a hover flyout to pick which item a macro uses.

**Keep this file short** (Lewis, 2026-12-21: it loads into every session and costs usage).
Per-version notes (what was asked, tried, confirmed, released) go in **`docs/notes-history.md`**,
newest version at the top of its version sections, not here. Grep that file for a version,
function or item when an old feature comes up. Only rules that apply to every session belong here.

## Folders (Lewis, 2026-11-01: "you can always access these files and folders")
- Project / git repo: `C:\Users\lewis\OneDrive\Documents\Coding Projects\Claude\WOW ADDONS\AutoMacros`
- Test client: `C:\Program Files (x86)\World of Warcraft\_classic_beta_\Interface\AddOns\AutoMacros`
  (Forever is tested here); also `_forever_\Interface\AddOns\AutoMacros`.
- **Run on Lewis's PC** (Lewis, 2026-11-01: "always run on the PC unless i specify
  otherwise"): work in a local Claude Code session with a Windows shell, not a cloud
  session (a cloud session can only read/write files; it can't run mklink, git.exe, gh).
- **`_forever_` gets a plain copy, not a junction** (Lewis, 2026-11-02, after the
  CurseForge app replaced the junction and deleted project files through it three times;
  Lewis runs off `_forever_` and lets the app update the addon there). After every build
  (before handing it over) run `& .\tools\sync_forever.ps1`: it checks every file the .toc
  lists + the Media icon exists, removes a junction as a link only
  ([IO.Directory]::Delete(path, $false)), replaces a plain folder, copies the files and
  prints the version. **Never make a junction to this folder again**, and never use
  Remove-Item -Recurse on a junction (it can delete the target's files).
  `tools\link_clients.bat` is out of date for `_forever_`.
- Lewis has given standing OK to read and write these. From a cloud session, ask for
  access to these exact folders at the start without asking him first (the access prompt
  still shows once per session).

## Target client — important
- **WoW Forever** (Blizzard's Forever client). NOT Turtle WoW, NOT retail, NOT vanilla 1.12.
  All API usage must work on Forever.
- Testing happens in the **uiforever.com browser UI simulator** (flavor=forever) as well as in game.
  The simulator has quirks (e.g. it may not report the mouse position reliably), so prefer
  event-based / self-checking logic over polling the cursor.
- Default Blizzard UI has no "hide macro labels" option, so the addon hides the macro name text
  on buttons holding its own macros itself (`/amac names` toggles this).

## Versioning — always follow
- **One version per session** (Lewis, 2026-11-01: "this session should be a bump, and
  have bugfixes to this session be 0.XXX.1"), **semver MAJOR.MINOR.PATCH**:
  - a session with new features or changed behaviour bumps the middle number once, patch
    0 (0.138.0 -> 0.139.0). Every change in that session goes into that same version;
    don't bump again per iteration;
  - a later session that only fixes bugs in it bumps the last number (0.139.0 -> 0.139.1);
  - once a version is committed and released, the next session starts a new one.
  - (Up to 0.138.0 every iteration got its own version.)
  - `1.0.0` = first stable release (Lewis, 2026-11-06). From here: 1.1.0 for a session with
    new features or changes, 1.0.1 for bug fixes only.
- **CHANGELOG.md**: every version gets an entry at the top (date, Added / Changed / Fixed /
  Removed), written for players, not code notes (those go in docs/notes-history.md).
  README.md has a "New features" section at the top: each released version since 1.1.0 gets
  its date and a few short bullets. Release notes (GitHub, so also CurseForge's file
  changelog) are the **full** CHANGELOG.md minus its title line.
- **GitHub Releases** are only for builds worth downloading. Every iteration is still
  committed and pushed.
- Keep previous versions; older builds go in a `previous/` folder (e.g. `previous/0.24.0/`).
  The top-level `AutoMacros.toc` and the `.lua` files it lists are always the current version
  (up to 0.101.0 it was one `AutoMacros.lua`).
- **Current version: 1.15.0** (released 2026-12-21).
- **Copy the current files (`AutoMacros.toc` + every `.lua` the .toc lists, keeping the
  `Games\<game>\` subfolders) into `previous/<version>/` BEFORE the first edit of a new
  version** (once per session, not per iteration) (missed twice; 0.32.0 had to be rebuilt by reversing edits). Bump the version
  in the .toc and in Core.lua's first line.
- When Lewis asks for a zip (for uploading to uiforever.com), build
  `releases/AutoMacros-<version>.zip` containing an `AutoMacros/` folder with only the
  addon files (`AutoMacros.toc`, the `.lua` files it lists **with their `Games/<game>/`
  subfolders**, and the `Media\AutoMacros.tga` icon since 0.129.0) — no CLAUDE.md,
  `tools/`, `previous/`, or `.git`. Entry names use forward slashes.
- **GitHub:** public repo https://github.com/goldenpipes/AutoMacros, branch `master`.
  git = Git for Windows, on PATH (since 2026-12-07; GitHub Desktop's bundled copy is gone). Push auth is
  the GitHub CLI `C:\Program Files\GitHub CLI\gh.exe` (logged in as goldenpipes; set up as
  git's credential helper for github.com in the global gitconfig). When a version is
  committed: `git push origin master`; for a release, also build the zip and
  `gh release create v<version> releases/AutoMacros-<version>.zip --title "AutoMacros <version>" --notes-file <the full CHANGELOG minus its title line>`
  (no `--prerelease`).
- **Every release is a full release (type release on CurseForge) unless Lewis says
  otherwise for that release** (Lewis, 2026-12-08: "i always want to push releases as a
  full release unless specified going forward"; replaces the 2026-11-01 pre-release
  default). Don't ask which type. Pre-release (`--prerelease`, beta) only when he asks.
- Lewis edits the Lua himself. Before building a new version, diff against the last one you
  produced and **merge his edits** — never overwrite them.
- **Every commit message ends with** a blank line and `Co-Authored-By: Claude
  <noreply@anthropic.com>` (Lewis, 2026-11-01: credit Claude on the repo; GitHub builds
  contributors from commits, there is no list to add someone to). Write the message with
  the Write tool and `git commit -F <file>` (no BOM). The README has a "Built with Claude"
  shields.io badge (logo=claude, D97757) linking to anthropic.com/claude-code.

## Before handing over any build — always
- Run `python -I tools\luacheck.py AutoMacros.toc`. For every file the .toc lists it checks
  block/bracket structure, the shared-table header, and the number of **top-level locals**:
  WoW's Lua 5.1 refuses a file with more than 200, and then NOTHING loads (0.30.0 broke this
  way). Since the split each file has only its header's 2.
  `python` is only the Microsoft Store stub on this PC (checked 2026-12-21): use GOG Galaxy's
  `C:\Program Files (x86)\GOG Galaxy\python\python.exe` (3.7.3) until Python is reinstalled.
- There is no Lua interpreter here; the checker is the only pre-flight test.
- Then copy the build into the game: `& .\tools\sync_forever.ps1` (see Folders). Lewis's
  own Lua edits only reach the game after the next copy.

## House rules (Lewis, 2026-12-07: modelled on EllesmereUI's CONTRIBUTING.md, internal only)
Every change is checked against these before it is handed over. Not published anywhere.
1. **Zero cost unless used.** A button or setting that is off, or not on any bar, costs
   nothing: no events registered, no hooks doing work, no OnUpdate, no tickers. Frames may be
   created inert at load; register events only while something needs them (see
   `SyncEventFrames` / `SetEventsOn` in Popout.lua, run from RefreshArrows).
2. **No behavior change without opt-in.** New settings default OFF unless Lewis asks for it on
   (as he did for Seals leaving out spells on your bars). Bug fixes may change behavior.
   New built-in buttons stay off until the player has something for them (AutoEnable).
3. **Low cost when used.** Event-driven, never OnUpdate polling (an OnUpdate only while
   something is shown or being dragged, and stopping itself); no wall-clock timers as logic
   gates; no per-event table building in hot paths; loop `ourButtons`, never all `buttons`,
   on busy events; coalesce bursts to one run per frame; unit events via RegisterUnitEvent.
4. **Zero taint, zero Lua errors.** Never call protected functions in combat (InCombatLockdown
   checks; secure snippets for what must work in combat); hooksecurefunc / HookScript only,
   never replace Blizzard functions; pcall around anything another addon or client may lack.
   Any game value compared or used as a key goes through Readable (retail secrets).
5. **Every client.** One codebase for Forever, Classic Era, TBC, MoP and retail. A change for
   one client must not affect another; per-game things go in `Games\<game>\Lists.lua`, not `if`
   checks. Prefer the `C_` API forms (C_Item, C_Spell, C_Container) with the old global as the
   fallback. Say which clients a change was tested on.
- **Code style:** Lua 5.1 only (no goto / labels); **ASCII only** in code, comments and strings
  (checked 2026-12-07: all files are; **except `Locales\*.lua`**, which hold the client languages'
  words in UTF-8); match the surrounding code and copy the nearest existing
  example (settings items, widgets); reuse shared helpers instead of writing copies.
- **Comments brief:** only what is needed to understand the code; no restating a line, **no
  change history or "(Lewis)" in new comments** (that goes here and in CHANGELOG.md). Older
  comments still have some (49 lines); trim them when touching that code, not in one sweep.
- **Other addons' code:** never read, search or summarize another addon's code unless it has an
  open-source licence or its author allows it (DaylightUI's AGENTS.md allows reading to learn,
  never copying; EllesmereUI's PLUGINS_API.md / SKINNING_API.md are written for plugin
  authors). Check the licence first. Only original code, nothing copied.
- **Research:** Blizzard's UI source (Gethe/wow-ui-source via `gh api`) and game data on
  wago.tools or Wowhead.
- **One focused change at a time**; screenshots (before/after) from Lewis for anything visual.

## Code layout (since 0.102.0)
- **Per-game files (since 0.121.0, Lewis: keep each game's things separate; only files a
  game needs go in its subfolder).** `Game.lua` loads first and sets `GAME` from the
  interface number: "forever" (16xxx), "classicera" (other < 20000), "tbc" (20000-49999,
  so a Wrath/Cata client would get TBC's lists), "mists" (50000-99999), "mainline"
  (>= 100000). Then `Games\Forever|ClassicEra|TBC|Mists|Mainline\
  Lists.lua`, each starting `if GAME ~= "<game>" then return end` after the header: every
  game file loads on every client but only the running game's sets anything. They hold
  TRAVEL_SPELLS, PROFESSION_SPELLS, TRACKING_SPELLS, PORTAL_SPELLS, HS_RANK, CREATE_HS,
  MANA_GEM_RANK, CONJURE_GEM, each with only that game's IDs (its expansion and earlier).
  Core keeps HEARTHSTONE and builds MADE from them. Something new that differs by game goes
  in those folders, not behind `if` checks in the shared files. (Not per-game .toc files:
  Forever's .toc suffix is unknown.)
- Files, in .toc (load) order: Game, Games\*\Lists, Core (lists, saved data, style, colours, CATALOG, on/off,
  Print/Note/Fail), Macros (bag scan, choosing, macro text, Find/Apply/DeleteManaged), Art
  (BLIZZ_ART, button art, StyleGlow, StyleArrow, popout bar art), Bars (POPOUT direction,
  finding action buttons, highlight, empty tooltip), Learning (Classify, LearnNew), Update
  (AutoEnable, UpdateCore, Update), Popout (the popout, indicators, labels), Widgets, Options
  (UI: Buttons page, availability, recipes, previews), OptionsPages (PAGES, BuildPage, the
  AddOns panel), Custom (your own buttons + their rows on the Buttons page; since 0.106.0),
  Welcome (first-login window, since 0.113.0), EllesmereUI, DaylightUI, Companion (since 1.9.0),
  Events (Schedule, bar watcher, migrations, Init, events, /amac).
- When searching code, keep to the top-level `*.lua`: `previous/` holds every old build.
- **Every file starts with** `local ADDON, ns = ...` / `setmetatable(ns, { __index = _G })` /
  `setfenv(1, ns)`: the addon's table is each file's environment. A name assigned at a
  file's top level (`function Update()`, `MACROS = {}`) is shared with all files; anything
  not ours falls through to _G. Use `local` only for what one file/function needs.
  **Real globals must be written as `_G.X`** (AutoMacrosDB, SLASH_AUTOMACROS1/2); a plain
  `X = ...` lands in the addon's table.
- Names resolve when code runs, so a function may use names another file defines later;
  only code that runs while the files load needs things from earlier files (order matters
  for e.g. CATALOG using TRAVEL_SPELLS).
- **Game functions that return an object look its mixin up in the caller's environment
  without the _G fallback** (C_ClassColor.GetClassColor -> "unable to find mixin or metatable
  (ColorMixin)", 0.104.2). Core.lua copies every `*Mixin` table from _G into ns at load
  (rawset). A mixin from a load-on-demand Blizzard addon loaded later would not be copied:
  if a new error names one, copy it too.

## Lasting gotchas (each learned the hard way; details in docs/notes-history.md)
- **Line endings are LF.** PowerShell WriteAllLines makes them CRLF: write with Edit / Python.
- **Testing an unreleased build:** the CurseForge app puts the released version back into
  `_forever_` over the test copy. Check the game folder's .toc version before trusting a test.
- **Retail secret values:** any game value compared or used as a key goes through Readable.
- **Tooltips:** never Show or ClearLines inside a TooltipDataProcessor post-call (DaylightUI
  then blinks); change a one-line tooltip in place. Read item text from C_TooltipInfo, never
  from a shown tooltip (other addons rewrite those, e.g. DaylightUI's ShortenStats).
- **Macros:** retail keeps macros sorted by name, so creating / renaming / deleting one moves
  others' indexes. Never trust a saved macro index without checking the name. GetActionInfo's
  macro number is not the GetMacroInfo index: match bar buttons by GetActionText (name).
  Macros on disk: `WTF\Account\<acct>\<realm>\<char>\macros-cache.txt`.
- **Defaults:** `type(x) == "table" and x[key]` gives false, not nil, when nothing is saved, so
  a default never applies (bit SkipOnBars and MiniCooldownsOn).
- **Updates:** bag-only updates are skipped when the bags look the same, so a button that
  comes to depend on stack counts must ask for a full update. Code that changes db.learned
  calls RebuildLearned or sets learnedStale.
- **Learning rules:** bump CLASSIFIER when the rules change. New English words in Classify
  need their stems in every `Locales\*.lua`. Items whose tooltip says nothing go in the
  Lists' LISTED_ITEMS / QUEST_ITEMS by ID. Lewis adds items with Shift+drop onto a button:
  they are the `how = "manual"` records in his saved data
  (`_forever_\WTF\Account\<acct>\SavedVariables\AutoMacros.lua`, after a /reload).
- **Art:** never size from texture regions or a mask from the area it should clip; size a mask
  like the button's IconMask. On Classic, SetAtlas's return value can't be trusted: check
  C_Texture.GetAtlasInfo first. Textures created on a retail action button itself drew white.
- **Forever:** SetRaidTarget and C_Ping.SendMacroPing are protected (use /tm and /ping macros);
  `/cwm` clears all only with the localized ALL word. Drag ends reach no secure handler.
- **uiforever simulator:** drops HookScript hooks put on before SecureHandlerWrapScript;
  IsPlayerSpell is false for every spell while name lookups answer for every spell; its
  cursor position is unreliable.
- **Looking things up:** spell / item IDs per game from wago.tools (`/db2/SpellName/csv?build=`,
  ItemSparse; builds from `/api/builds`). Wowhead Forever XML (`/forever/item=<id>&xml`) one
  request at a time, 1.2 s apart (it blocks bursts with 403 / 202). Blizzard's UI source via
  `gh api repos/Gethe/wow-ui-source/contents/<path> -H "Accept: application/vnd.github.raw"`.
  Reading AutoBar's code is OK (Lewis, 2026-12-20); still write our own, never copy.
- **Debug commands:** `/amac debug` (bar buttons and categories), `/amac perf` (slow updates).
- **Browser pane:** cookies are Shared, so the CurseForge login survives restarts. On load the
  author site flashes a welcome popup and a 401: wait ~5 s before deciding it is signed out.

## CurseForge (2026-10-27)
- Lewis is releasing on CurseForge as **Forever only** for now, as a pre-release (CurseForge
  release type Beta). **WoW Forever's beta is over** (the game is out): don't call the
  game or the addon a Forever beta in shown text.
- Forever-only build: `releases\AutoMacros-<v>-forever.zip` = the normal files with the
  .toc's Interface line cut to `16001` and only `Games\Forever\` listed/included (built
  by a one-off PowerShell step; the repo .toc stays all-clients). CurseForge text (summary,
  description, file changelog) in `releases\curseforge-<v>.md`; logo
  `releases\AutoMacros-logo.png` from `tools\make_logo.ps1` (System.Drawing: button with a
  red potion, popout above with mana potion and green elixir, the selected one ringed in
  gold). releases/ is gitignored; Lewis creates the project and uploads himself.
- Unknown: whether CurseForge lists a WoW Forever game version yet.
- **README.md is also the CurseForge description** (Lewis, 2026-10-28). CurseForge has no
  API for the description (only file uploads), so Lewis pastes README.md into CurseForge's
  editor (Markdown mode) by hand. Keep the README **plain Markdown, no HTML, every link
  and image a full https:// address** (images from
  `https://raw.githubusercontent.com/goldenpipes/AutoMacros/master/docs/...`; no relative
  paths like `../../releases` or `CHANGELOG.md`). Whenever a version changes the README,
  tell Lewis to paste it into CurseForge again. Lewis pasted it in on 2026-10-28.
- **README paste through the browser pane: always do it** (Lewis, 2026-12-15: "yes always"): on every
  release that changes the README, update the CurseForge description too, without asking. Lewis is
  signed in there (Log in with Google; the Twitch login is another account):
  authors.curseforge.com/#/projects/1769719/description; check the profile says SchwansCS and the mode
  is Markdown (its default now). **Works** (1.12.1): the visible `.tiptap.ProseMirror` has `.editor`;
  one paragraph per line, so add only what changed with `editor.commands.insertContentAt(pos, [plain
  paragraph nodes], { applyInputRules: false, applyPasteRules: false })`, check the preview, Save
  ("Changes saved successfully"), then check the public page. **1.13.0: the editor was in WYSIWYG mode** with
  real headings, lists and a table: insert formatted nodes there (a bold run + bulletList / listItem), not Markdown text;
  look at `editor.state.doc` first. Signed out: the sign-in is Lewis's, so
  ask. Never change anything else there. Backup: `releases\curseforge-description.md`.
- The CurseForge project **is approved and public** (checked 2026-11-01 in the browser
  pane: https://www.curseforge.com/wow/addons/automacros, by SchwansCS, 27 downloads).
  Scripts get 403 from curseforge.com (bot check); use the browser pane to look. The
  README links it in the Installing step and has a badge first in the badge row:
  shields.io `curseforge/dt/1769719` (logo=curseforge, color F16436, live download count).
- **Automatic upload** (`.github/workflows/curseforge.yml`): on every published GitHub
  release (or by hand for a tag) it runs luacheck, builds the Forever zip with
  `tools/build_zip.py --game forever` and POSTs it to
  `https://wow.curseforge.com/api/projects/<id>/upload-file` (header X-Api-Token; metadata:
  release notes as markdown changelog, displayName = zip name, releaseType beta for a
  pre-release else release, gameVersions = IDs looked up by name from /api/game/versions).
  Needs repo secret `CF_API_TOKEN` and variables `CF_PROJECT_ID`, `CF_GAME_VERSIONS`
  (names, comma-separated; an unknown name makes the run print the names CurseForge has).
  Lewis set them: project **1769719**, game version **1.60.1** (CurseForge id 17053).
  **Works:** first run (by hand for v0.128.0, run 40596286177) uploaded
  AutoMacros-0.128.0-forever as beta, file id 9347729. It checks out the release tag into
  `src/` and the default branch into `ci/`, and builds src with ci's tools
  (`build_zip.py --root src`), so older tags build too. Releasing = `gh release create`
  as before; the upload follows by itself (watch the Actions tab / `gh run list`).
  Pushing workflow files needed the CLI's `workflow` scope (added 2026-10-27).
- **Logos (2026-12-18), all from `tools\make_logo.ps1`** (its header has the commands). Lewis's
  names, by the size they are shown at:
  - **A = large**: README logo `docs/logo.png` ("AutoMacros" in white Friz Quadrata over the bar
    capture, sunset screenshot, white rim; the default build).
  - **C = medium, 40 px and up**: the transparent "/amac" bar (white Arial Narrow, no meat):
    `-Bare -Layout side -Text /amac -Font 'Arial Narrow*' -CapW 406`.
  - **B = under 40 px**: `-Layout icon` (Whirlwind and Restore Health with a potion above, dark
    white-rimmed square). The AddOn List icon `Media\AutoMacros.tga` (drawn ~16 px there).
  - CurseForge avatar = C (Lewis's choice, 2026-12-18): `releases\AutoMacros-avatar-amac.png`
    (512, Lewis uploads it by hand on the project's General tab). `releases\AutoMacros-logo.png` is B.
  - Fonts come from tools\logo (git-ignored; Lewis's game FRIZQT__/ARIALN files are replaced by a font changer, so they are found by the name inside the file).
- `tools/build_zip.py [--game <game>]` builds release zips (all games, or one game's
  Interface number + Games folder); use it instead of hand-made PowerShell zips. It and
  luacheck.py read the .toc's `\` paths on Linux too.

## Releases (2026-10-27)
- Lewis wants **only the latest release shown on GitHub**: v0.128.1 published as a
  pre-release (notes: changelog since 0.120.0), then every older release deleted with its
  tag (`gh release delete <tag> --cleanup-tag --yes`). `git fetch --prune --prune-tags` also
  dropped the local-only tags v0.24.0/v0.25.0 (commits e2d8a82, 3b7af1a still there).
  **Since 1.4.0 (Lewis, 2026-11-22): keep every release** on GitHub (and CurseForge); never
  delete one or ask about it. Releases deleted before 1.4.0 stay gone (no backfill).
- v0.128.1's CurseForge upload ran by itself off the release (run 40597397284, file id
  9347782): the automatic path works.

