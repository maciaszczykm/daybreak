# Daybreak

[![CI](https://github.com/maciaszczykm/daybreak/actions/workflows/ci.yml/badge.svg)](https://github.com/maciaszczykm/daybreak/actions/workflows/ci.yml)

Keep your Mac awake from the menu bar. Choose how long it should stay awake and
whether to keep the display on. A sunrise marks the start of a session. The moon
returns when your Mac can sleep again.

<p align="center">
  <img src="assets/demo.png" width="364" alt="Daybreak at night with Keep awake, then at sunrise with End session">
</p>

## Install

Daybreak runs on macOS 14 or later. [Build from source](#build-from-source) to try it
before the first Daybreak release. Once the renamed Homebrew cask is available, install it with

```zsh
brew install --cask maciaszczykm/tap/daybreak
```

The cask installs `Daybreak.app` in Applications and links the `daybreak` command.
It supports Apple silicon and Intel. The app is signed ad hoc and has not been
notarized by Apple. The cask removes the download's quarantine attribute.

Daybreak has its own preferences. Quit any earlier version and disable its login
item before switching. **Open at login** is enabled by default on first launch.

## Using Daybreak

<p align="center">
  <img src="assets/menubar.png" width="98" alt="Daybreak in the menu bar, with a rising sun when active and a crescent moon when off">
</p>

- Click the menu bar icon and choose **Keep awake** (or **∞** when timer controls
  are shown) for an open-ended session. **End session** lets your Mac sleep as usual.
- In **Settings → Session duration**, enable **Show timer controls**. Pick **30m**, **1h**,
  **2h**, or tap the stopwatch button to enter a custom duration (`45m`, `1h 30m`, `2d 4h`, up to less than a
  year) or 24-hour clock time (`18:30`) directly in the panel. Picking another duration
  restarts the timer.
- The panel shows the end time and time remaining. The sun sets as the session
  progresses. Birds cross the daytime sky and shooting stars appear at night.
  Reduce Motion keeps the scene still.
- In **Settings → Keeping awake**, use **Keep display on** to choose whether the screen
  may sleep during a session. You can set this before starting.
- In **Session duration**, toggle timer controls, the menu bar countdown (`45s`, `42m`, `1h 30m`,
  `10h`), and seconds in the panel. Hiding timer controls leaves a running timer intact.
- In **Settings → General**, **When opened** defaults to **Off**. Choose **As before** to
  restore the previous state (a timer resumes only if its deadline is still in the future), or **On**.
- In **General**, choose English, Polish or the system language. Opening Settings fades the landscape
  into a warm daytime or moonlit-blue nighttime sky.

Right-click, Option-click or Control-click the menu bar icon to toggle Daybreak.
Enable **⌃⌥D** in Settings for a global shortcut. In the main panel, use Space or
Return to toggle, ⌘, for Settings and Escape to go back or close the panel.

## What it does and does not stop

Daybreak asks macOS not to sleep, the way `caffeinate` and video players do. That stops the sleep
that comes when nobody has used the Mac for a while. It changes none of your settings: when
Daybreak is turned off, quits or crashes, the Mac sleeps as it did before.

It does not stop the sleep you ask for yourself:

- **Closing the lid** still puts a MacBook to sleep, unless it is plugged in with a display
  attached.
- **Sleep** in the Apple menu and the power button work as always.
- A battery that runs out still turns the Mac off.

With **Keep display on** turned off, the display may go dark and the Mac may lock, as your
settings say; what was running keeps running.

`just assertions` in this repository, or `pmset -g assertions`, shows what macOS is being asked
by whom. Daybreak's line reads "Daybreak is turned on".

## Requirements

- macOS 14 or later

## Build from source

With the Xcode Command Line Tools, build the app into a folder of your choice:

```bash
./build.sh ~/Applications
```

This builds the Swift package and wraps it into `Daybreak.app` there. For the `daybreak` command,
link the app's binary into a folder on your `PATH`:

```bash
ln -s ~/Applications/Daybreak.app/Contents/MacOS/Daybreak /usr/local/bin/daybreak
```

## Working on it

The chores are recipes in the `justfile`; [just](https://just.systems) runs them, and `just` on
its own lists them. They use a copy of the app built into `.build/app`, apart from an installed
one.

| | |
|---|---|
| `just run` | Build, and open this copy in place of the running Daybreak |
| `just stop` | Quit it and go back to the installed copy |
| `just test` | Run the tests |
| `just format` | Put the Swift code in the project's style; `just lint` only checks it |
| `just security` | Check for security mistakes; see [SECURITY.md](SECURITY.md) |
| `just assertions` | Print what macOS is asked to keep awake, and by whom |
| `just snapshot <file.png> [options]` | Render the panel to a picture, to check its look |
| `just screenshot` | Redo `assets/screenshot.png`, the panel's picture |
| `just demo` | Redo the animation above |
| `just snapshot-label <file.png> [--sample]` | Render the menu bar item to a picture, to check its look |
| `just menubar` | Redo the menu bar picture above |
| `just social` | Redo `assets/social.png`, the picture GitHub shows for a shared link |
| `just notes [version]` | Print a version's release notes from `CHANGELOG.md`; `just check-notes` checks every version has some |
| `just release <version>` | Tag a version; GitHub then builds the download and updates the cask |

`swift scripts/icon.swift` redraws the app icon.

## Command line

```
daybreak on | off | toggle            keep the Mac awake, stop, or switch between the two
daybreak status                       print on or off
daybreak shell-init                   print zsh completion
daybreak --help | -h | --version      print these forms, or the version
```

The command tells the menu bar app what to do, since that is what holds the Mac awake.
`daybreak on` opens the app if it is not running, and turns it on whatever **When opened** says. `daybreak status` prints `off` while the app is
not running, whatever it was doing when it quit.

To keep the Mac awake for as long as one command runs and no longer, macOS has its own:
`caffeinate make`.

For completion, add this to `.zshrc` after `compinit`:

```zsh
(( $+commands[daybreak] )) && eval "$(daybreak shell-init)"
```

## What it touches

Daybreak makes no network requests, reads no files of other apps, starts no other program and
asks for no permissions. It keeps its few settings (on or off, session times, timer controls, the display switch, what
it does when opened, the shortcut, the language) in its own preferences, `io.github.maciaszczykm.daybreak`.

## License

[MIT](LICENSE). Daybreak comes with no warranty; you use it at your own risk.
