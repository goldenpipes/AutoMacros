# AutoMacros

WoW addon: scans the bags and keeps draggable macros for consumables (potions, food, water,
bandages, buffs...) on the best item, with a hover popout to pick another. Replaces AutoBar's bar.

**Keep this file short** (it loads every session). Per-version notes go in `docs/notes-history.md`
(grep it for a version, function or item). Details: `docs/reference.md` (folders, code layout,
gotchas, lookups, uiforever simulator). Releases: `docs/releasing.md`.

## Basics
- Repo: `C:\Users\lewis\OneDrive\Documents\Coding Projects\Claude\WOW ADDONS\AutoMacros`; game copy
  `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\AutoMacros`. Second game copy
  `C:\OctoWoW Forever\_forever_\Interface\AddOns\AutoMacros`. Standing OK to read/write all three. Work on Lewis's PC.
- Target: **WoW Forever** (not Turtle, not retail-only, not 1.12), but one codebase for Forever,
  Classic Era, TBC, MoP and retail. Prefer event-based logic; the uiforever simulator is also used.
- **Never make a junction to `_forever_`**, never Remove-Item -Recurse on a junction. Copy with
  `& .\tools\sync_forever.ps1`. The CurseForge app may put the released build back there: check
  the game folder's .toc version before trusting a test.

## Versioning
- **One version per session**, semver: new features/changes bump the middle number once (1.15.0);
  a later bug-fix-only session bumps the last (1.15.1). A released version is never reused.
- **Current version: 1.16.1** (not released yet; last release 1.16.0, 2026-12-22).
- **Before the first edit of a new version**, copy `AutoMacros.toc` + every file it lists (keeping
  `Games\<game>\`) into `previous/<version>/`. Bump the .toc and Core.lua's first line.
- CHANGELOG.md entry at the top for players (date; Added / Changed / Fixed / Removed; US spelling).
  README "New features": date + a few short bullets per released version.
- Lewis edits the Lua himself: diff against your last build and **merge his edits**, never overwrite.
- Commit, push or release only when asked. Commit message via Write + `git commit -F <file>`
  (no BOM), ending with a blank line and `Co-Authored-By: Claude <noreply@anthropic.com>`.
- **Releasing:** read `docs/releasing.md` first. Every release is a full release unless Lewis says
  otherwise (don't ask); keep every release. The CurseForge description is short and only links to
  GitHub (README, CHANGELOG, releases); Lewis pastes it himself, no browser pane. Never call WoW
  Forever a beta.

## Before handing over any build
- `"C:\Program Files (x86)\GOG Galaxy\python\python.exe" -I tools\luacheck.py AutoMacros.toc`
  (`python` is only the Store stub here). It checks structure and the 200 top-level locals limit
  (over it, nothing loads). No Lua interpreter exists; this is the only pre-flight test.
- Then `& .\tools\sync_forever.ps1` (copies to both game folders).

## House rules
1. **Zero cost unless used:** an off setting or a button not on a bar registers no events, hooks,
   OnUpdate or tickers (`SyncEventFrames` / `SetEventsOn` in Popout.lua).
2. **No behavior change without opt-in:** new settings default OFF unless Lewis asks for on. New
   built-in buttons stay off until the player has something for them (AutoEnable).
3. **Low cost when used:** event-driven; OnUpdate only while shown/dragging and stopping itself; no
   wall-clock gates; no per-event tables in hot paths; loop `ourButtons`, not `buttons`; coalesce
   bursts to one run per frame; RegisterUnitEvent.
4. **Zero taint, zero errors:** no protected calls in combat (InCombatLockdown; secure snippets);
   hooksecurefunc / HookScript only; pcall what another addon or client may lack; any game value
   compared or used as a key goes through Readable (retail secrets).
5. **Every client:** per-game data in `Games\<game>\Lists.lua`, not `if` checks; `C_` APIs first
   with the old global as fallback; say which clients were tested.
- Lua 5.1 (no goto). **ASCII only** except `Locales\*.lua`. LF line endings (edit with Edit /
  Python, not PowerShell WriteAllLines). Copy the nearest existing example; reuse helpers.
- Comments brief; no history or "(Lewis)" in new comments (trim old ones when touching that code).
- Every file starts `local ADDON, ns = ...` / `setmetatable(ns, { __index = _G })` / `setfenv(1, ns)`:
  top-level names are shared across files; **real globals are `_G.X`** (AutoMacrosDB, SLASH_*).
- Search only top-level `*.lua` (`previous/` holds old builds).
- Other addons' code: only with an open-source licence or the author's OK; never copy.
- One focused change at a time; screenshots from Lewis for anything visual.
- Debug: `/amac debug`, `/amac perf`.
