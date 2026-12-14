# Daybreak

A macOS menu bar app that keeps the Mac from going to sleep while it is turned on. See
`README.md` for what it does and what it does not stop.

## Layout

- `Package.swift`: the Swift package; one executable target, `Daybreak`.
- `Sources/Daybreak/`: the app and the `daybreak` command line.
  - `main.swift`: the entry point; the only file with top-level statements.
  - `Settings.swift`: where the settings are kept, and the ones that say what the app does: on or
    off, whether the display is kept on, and what it does when opened.
  - `Awake.swift`: keeping the Mac awake: which power assertion the settings ask for, and
    `PowerHold`, which holds it. Taking and giving back an assertion come in from outside, so
    that tests keep no Mac awake.
  - `Language.swift`: the interface's language and its Polish text.
  - `MenuBarIcon.swift`: the menu bar and header sun and moon.
  - `Session.swift`, `TimerSheet.swift`: deadlines, countdown text and the timer editor.
  - `Landscape.swift`: daylight, the moving sun, moon and mountain layers.
  - `PanelModel.swift`: what the panel shows, what its controls do, and the settings as it shows
    them.
  - `Palette.swift`, `PanelControls.swift`, `PanelView.swift`, `SettingsView.swift`: the panel's
    views.
  - `ViewState.swift`: `@ViewState`, used in views where SwiftUI code would use `@State`. That
    one is a macro whose plugin comes only with Xcode, so it does not build here.
  - `Motion.swift`: birds, shooting stars and Reduce Motion. Snapshots are still.
  - `Shortcut.swift`: the ⌃⌥D hot key that turns Daybreak on or off from any app, when it is
    turned on.
  - `Keeper.swift`: the app delegate: what it keeps and how it starts. Its behaviour is in
    extensions: `Keeper+Awake.swift` (turning on and off, the menu bar's sun and moon),
    `Keeper+Panel.swift` (showing and redrawing the panel, its keys) and `Keeper+Settings.swift`.
  - `CommandLine.swift`: the `daybreak on|off|toggle|status` commands and zsh completion. What
    the arguments mean is worked out apart from acting on it, so that it can be tested. The
    command does not hold the Mac awake itself: it tells the running app, or starts it.
  - `Snapshots.swift`: `--snapshot` and `--snapshot-label`.
- `scripts/`: the security check and the drawing scripts: `icon.swift` draws the app icon
  (`swift scripts/icon.swift`), `social.swift` the social preview (`just social`), `demo.swift`
  joins the README animation (`just demo`). Keep the app icon in sync with the landscape.
- `scripts/security.sh`: the security check (`just security`): no networking, tokens, keychain,
  other programs or packages, no committed secrets, and gitleaks, actionlint and zizmor where
  installed.
- `SECURITY.md`: how to report a problem, and the ways Daybreak could be attacked. Keep it true
  when a change adds or removes one.
- `Tests/DaybreakTests/`: the tests.
- `justfile`: the chores: build, run, test, snapshots, release.
- `.github/workflows/ci.yml`: on every push and pull request, checks the style, runs the tests and
  builds the app, and checks that every version has release notes.
- `.github/workflows/security.yml`: on pull requests, on `main` and weekly, runs the security
  check with every scanner.
- `.github/workflows/release.yml`: on a version tag, publishes the release; see Releasing.
- `CHANGELOG.md`: what changed in each version; see Releasing.
- `build.sh`: `./build.sh <folder> [--universal]` runs `swift build`, wraps the binary into
  `Daybreak.app` in that folder and signs it ad hoc; `--universal` builds for Intel as well.
  Command Line Tools are enough; there is no Xcode project, though Xcode can open the folder as
  a package.
- `notes.sh`: `./notes.sh <version>` prints that version's section of `CHANGELOG.md`, the
  release's notes, and fails if there is none; `./notes.sh --check` fails if any tagged version
  or published GitHub release has none. `just release`, the Release workflow and CI all use it.
- `assets/AppIcon.icns`: the app icon.
- `assets/screenshot.png`: the panel's picture, used in the social preview and in pull requests.
- `assets/demo.png`: the animation of the panel shown in `README.md`.
- `assets/menubar.png`: the menu bar item's picture shown in `README.md`.
- `assets/social.png`: the repository's social preview, the picture shown when a link to it is shared.

## Build and check

The chores are recipes in the `justfile`; `just` lists them. They build a copy of the app into
`.build/app` and use that copy, never the one in `/Applications`: the `daybreak` on the PATH is
the installed release, so do not check a change with it.

- `just run` builds and opens this copy in place of the running Daybreak; `just stop` quits it and
  opens the installed one. Both may quit a running copy of Daybreak.
- `just format` puts the Swift code in the project's style, set in `.swift-format`: two spaces,
  lines up to 120 characters. Run it before committing; `just lint` checks without changing
  anything, and must pass.
- `just test` runs the tests. Run them after any change to what they cover, and add one for new
  logic that decides what is held, reads settings, reads the command line or picks wording.
- `just assertions` prints what macOS is asked to keep awake, and by whom. It is how to check
  that the app really holds the Mac awake: its line, "Daybreak is turned on", is there while it
  is on, as `PreventUserIdleDisplaySleep` or, with the display's switch off,
  `PreventUserIdleSystemSleep`, and gone when it is turned off or quits.
- `just snapshot <file.png> [--sample] [--on] [--off] [--no-display] [--dark] [--lang pl|en]
  [--custom] [--duration 30m|1h|2h] [--compact] [--settings [--dropdown opening|language]]` renders the panel: `--on` and `--off` show it turned on or
  off, `--no-display` with the display's switch off, `--settings` the settings, `--dropdown` with
  their menu open, `--dark` a dark backdrop in place of the grey one. Without `--sample` it shows
  this Mac's own settings.
- `just snapshot-label <file.png> [--sample]` renders the menu bar item at night, by day and every
  frame in between. With `--sample` it renders the picture for publishing instead: the item on
  and off, on a light and a dark menu bar.

The tests live in `Tests/DaybreakTests/` and use Swift Testing. They cover the parts with no
screen: which assertion the settings ask for and how `PowerHold` takes and gives them back (with
a stand-in for macOS), the settings' defaults, what the command line makes of its arguments, the
sun trajectory, and the Polish text. Tests that depend on the interface's language belong in
`LanguageTests`, which runs one test at a time because the language is one value for the whole
process. Nothing in the tests keeps the Mac awake, or reads or writes any settings on this Mac.

The panel and menu bar have no tests. Check their look from snapshots, and look at the picture.

## Releasing

Daybreak is installed with Homebrew from the tap `maciaszczykm/tap`, the repository
`maciaszczykm/homebrew-tap`. Its `Casks/daybreak.rb` downloads a release's zip, puts
`Daybreak.app` in `/Applications` and links the `daybreak` command. The app is signed ad hoc and
not notarized, so the cask takes the quarantine mark off it; keep that step, or macOS will refuse
to open the app. Use the full cask name `maciaszczykm/tap/daybreak`.

Every change a user would notice gets a line under Unreleased in `CHANGELOG.md`, in the same
change. Those lines become the release's notes.

No release goes out without notes. `just release` refuses when Unreleased is empty, the Release
workflow reads the notes with `notes.sh` before it builds and stops if there are none, and CI's
Release notes job runs `./notes.sh --check` (`just check-notes`) on every push and pull
request: every version tag must keep its section in the changelog, and every published GitHub
release must have a body. So do not delete or rename a released version's section, and do not
make a release by hand without `--notes-file`. `just notes <version>` prints a version's notes.

`just release <version>` releases one, from a clean `main`: it runs the linter and the tests,
sets the version in `Info.plist`, dates the Unreleased section of the changelog, commits, tags
`v<version>` and pushes both. The Release workflow takes over from the tag: it builds the app
for Apple silicon and Intel, publishes the GitHub release with the zip and the notes, sets the
cask's `version` and `sha256` in the tap, installs that cask to check it, and pushes it there.
The push uses the `TAP_TOKEN` secret, a token that can write to the tap and nothing else; the
workflow stops before publishing anything if it is missing. Do not edit the cask's `version` or
`sha256` by hand; other changes to the cask are made in the tap. Release only when asked to.

## Keep the README and its pictures current

Do all of these as part of any change, not as a follow-up:

- **README.md:** update it whenever a change affects what it describes: features, what is and is
  not stopped from sleeping, requirements, install steps, command line forms, settings.
- **screenshot.png:** regenerate it whenever the panel's look or content changes (layout, colours,
  text, icons, the landscape, controls), then look at the result before finishing:

  ```bash
  just screenshot
  ```

  The recipe renders with `--sample --lang en`. `--sample` shows Daybreak turned on and ignores
  this Mac's settings; `--lang en` keeps the picture English on a Mac in another language.
- **demo.png:** regenerate it with `just demo` whenever `screenshot.png` would change, then look
  at the result. It is an animated PNG of the panel off, then on.
- **menubar.png:** regenerate it with `just menubar` whenever the menu bar item's look changes,
  then look at the result.
- **AppIcon.icns:** redraw it with `swift scripts/icon.swift` whenever the landscape design changes.
- **social.png:** regenerate it with `just social` whenever `screenshot.png` or the app icon
  changes, or what its text says is no longer true, then look at the result. GitHub does not read
  it from the repository and has no API for setting it, so when it changes, tell the user to
  upload it again: the repository's Settings, General, Social preview.

## Pull requests

A pull request that changes how the app looks (the panel, its settings, the menu bar item) shows
the result in its description, as a picture; put the look before next to it when that helps to
compare. Do not open one without it.

- For the panel, `screenshot.png` as regenerated in the same change is that picture. Link it by
  commit, so that it keeps showing what the pull request did:
  `https://raw.githubusercontent.com/maciaszczykm/daybreak/<commit>/assets/screenshot.png`. The
  same address with the commit the branch started from is the look before.
- For the menu bar item, `menubar.png` is that picture, linked by commit in the same way.
- For what the two pictures do not show (the settings, the panel turned off, the sunrise frames),
  render it with `just snapshot` or `just snapshot-label`, with `--sample`. Such a picture has to
  be uploaded to GitHub by hand; if you cannot, say which pictures are missing and where they
  are.

## Languages

The interface is in English and Polish, following the Mac unless one is picked in the settings;
the command line is English only. Polish text lives in `polishText` in
`Sources/Daybreak/Language.swift`, keyed by the English text and looked up with `tr(...)`;
sentences with a name in them are written out in both languages where they are built. Any new or
changed interface text needs its Polish counterpart in the same change. Check both with
`just snapshot <file.png> --lang pl` and `--lang en`.

## Rules

- Daybreak keeps the Mac awake with a power assertion and nothing else. Do not change the Mac's
  settings (`pmset`, Energy settings), ask for administrator rights, or work around a closed
  lid: when Daybreak is off or gone, the Mac must sleep exactly as it did before.
- Only the menu bar app holds the assertion. The command line tells it what to do.
- No network requests, no reading of other apps' files, no starting of other programs, no
  packages. `just security` checks this.
