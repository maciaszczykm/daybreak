# Security

## Reporting a problem

Report it privately, through **Report a vulnerability** on the repository's
[Security tab](https://github.com/maciaszczykm/daybreak/security), not in a public issue. Only
the latest release is fixed.

## What is at stake

Daybreak holds no secrets and reads none. All it does is ask macOS not to sleep, which any app
may ask; the worst it can be made to do is keep a Mac and its display awake, or stop doing so.
A display that stays on does not lock by itself, so a Mac left alone with Daybreak on is open to
whoever walks up to it. It makes no network requests, reads no files of other apps, starts no
other program, has no third-party packages, and asks for no special permissions from macOS: its
keyboard shortcut is a hot key, which needs none.

## Attack vectors

| Way in | What could happen | What stands against it |
|---|---|---|
| The release download | A changed build reaches everyone who upgrades. The app is signed ad hoc, is not notarized, and the cask removes its quarantine mark, so macOS checks nothing. | The cask pins the zip's SHA-256. Both the zip and the pin rest on this GitHub account and the release workflow. |
| The release workflow | A taken-over action, or a stolen `TAP_TOKEN`, publishes a release or changes the cask. | Actions are pinned to a commit, and only the last step is given the token, which is meant to write to the tap only. |
| A pull request | Code that runs in CI or ends up in a release. | CI runs on `pull_request` with read access and no secrets. |
| The `daybreak` command's messages | Anything running as you can send the running app the same "on" and "off" the command sends, open it with `--turn-on`, or write its preferences. | Nothing: they carry no data and can only turn Daybreak on or off, which whatever runs as you could do by asking macOS itself. |
| An unattended Mac | With the display kept on, the Mac does not lock when left alone. | Turning **Keep display on** off lets the display sleep and the Mac lock while it stays awake. Locking by hand always works. |
| Other software running as you | It could try to load its code into Daybreak. | The hardened runtime keeps it from doing so. |

## Checks

`just security` runs [`scripts/security.sh`](scripts/security.sh): that the code has no
networking, tokens or keychain use, starts no other program and has no packages, and that no
secret of a known shape was committed. With gitleaks, actionlint and zizmor installed it runs
those too. The Security workflow runs all of them on pull requests, on `main` and every week.
