# Releasing AutoMacros

Read this before a release, a zip, or CurseForge work. Moved out of CLAUDE.md on 2026-12-21
(Lewis: keep CLAUDE.md small, it loads into every session).

## Steps for a release (as done for 1.15.1)
1. luacheck, `tools/build_zip.py`, sync; commit (`git commit -F <file>`), `git push origin master`.
2. Notes file = CHANGELOG.md minus its title line; `gh release create v<v> releases/AutoMacros-<v>.zip
   --title "AutoMacros <v>" --notes-file <notes>` (gh in Bash: `export PATH="$PATH:/c/Program Files/GitHub CLI"`).
3. `gh run watch <id>`: the CurseForge workflow uploads by itself; its log prints the file id.
   The uploaded file's changelog on CurseForge is the full CHANGELOG.md as it is at release (the release
   notes), so every version needs its entry (Keep a Changelog style: newest first, date, Added / Changed /
   Fixed / Removed) before release. Files already uploaded keep the changelog they were uploaded with.
4. CurseForge description: short text with GitHub links only (releases\curseforge-description-links.md).
   Lewis pastes it himself. No browser pane (it uses too much usage).
5. CLAUDE.md "Current version" -> released; release line at the top of the version's section in
   docs/notes-history.md (commit, run, file id); commit "Notes: v<v> released" and push.

## Zips and GitHub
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

