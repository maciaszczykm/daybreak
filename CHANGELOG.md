# Changelog

What changed in each version of Daybreak, newest first. Changes that are merged but not yet
released are listed under Unreleased.

## Unreleased

## 2.0.1 — 2026-12-15

- Settings are grouped under General, Keeping awake and Session duration.

## 2.0.0 — 2026-12-15

- The main button changes colour in sync with the sky and uses a centred text label.
- Startup settings sit together. Selected timers and switches use accent colours, and
  the remaining time matches the serif end time.
- The panel fits each view, with larger back buttons, compact timer presets and pointer highlights.
- The timer uses the same serif heading as the rest of the panel. The menu bar uses a thinner
  sun and moon and the system menu bar font for the countdown.
- Daybreak has a new name, app icon, menu bar sun and moon, and a new command, `daybreak`.
  It uses a fresh preferences domain. Set up login and the optional ⌃⌥D shortcut again.
- The panel changes from night to sunrise when a session begins. Birds fly over the
  hills by day and shooting stars appear at night. Reduce Motion keeps the landscape still.
- Start a `30m`, `1h` or `2h` timer, or type a custom duration (`45m`, `1h 30m`) or clock
  time (`18:30`) inline in the main panel.
- The sun descends toward the deadline. Remaining time appears in the panel (with seconds on
  by default) and optionally in the menu bar (`45s`, `42m`, `1h 30m`, `10h`).
- Timers keep their original deadline through sleep and relaunch when **When opened**
  is set to **As before** (defaults to **Off**; **Open at login** defaults to **On**).
- Settings use compact switches, single-line hints, slim dropdowns, and moonlit blue at night.
  The version is available via `daybreak --version`.
- Night controls use moonlight blue. The Polish Keep awake button reads “Nie usypiaj”.

## 1.2.1 — 2026-12-10

- Refined the menu bar icon to match the weight of nearby system icons.

## 1.2.0 — 2026-12-10

- Grouped the settings and quit buttons in the panel footer.

## 1.1.0 — 2026-12-10

- Added **When opened** to restore the previous state or always start on or off.

## 1.0.0 — 2026-12-07

- First release with a menu bar switch, optional display hold, keyboard shortcut,
  command-line controls, saved state and English and Polish translations.
