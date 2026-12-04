# Changelog

## 3.1.3 — 2026-12-04
- Help: back to the original shadow logo, which is cliscrpy's look, now in peach (#F6B58E; 256-color terminals get the closest match). The phone icon keeps the narrow `►` arrows, so its row no longer shifts.
- Help: every command icon is a color emoji that takes two columns, checked in COSMIC Terminal. Plain symbols (close, restart, status, record, rename, awake, config, update) looked tiny or gray, some emoji (❌ ☕ 🆙) were drawn one column wide and shifted their row, and the doctor stethoscope (Unicode 12) was missing from older emoji fonts.
- `update` installs the latest release instead of whatever is on `main`, and says when you're already up to date.
- `update` and `uninstall` on a Homebrew or AUR install tell you the package manager command, instead of putting a second copy in `~/.local/bin`.
- `rename` reopens an open mirror under the new name, so `close` and `restart` find it.
- `record` keeps the sound when `AUDIO=on`.
- `doctor` only reports errors from the last 24 hours and ignores scrcpy's own warnings (like retrying another port).

## 3.1.2 — 2026-12-04
- Help: the logo uses solid blocks only, so it looks right in every terminal (the box-drawing shadow broke apart in COSMIC Terminal).
- Help: the logo's phone icon and the `remove` row no longer shift sideways in terminals that draw some symbols as wide emoji.

## 3.1.1 — 2026-12-04
- Mirror windows open at the phone's exact shape, with no black bars at the sides (seen on COSMIC with several monitors). New `WINDOW_HEIGHT` setting: 900 by default on Linux, `0` lets scrcpy pick the size as before. A `--window-width`/`--window-height` in `EXTRA_ARGS` still wins.

## 3.1 — 2026-11-28
- `uninstall-app <package> [name]`: uninstall an app from every phone in parallel. Says plainly when the app isn't installed.
- Help: icons that every terminal font has (🔄 reconnect, 💻 run) and a wider command column.

## 3.0 — 2026-11-28

### Fleet control
- `install <apk> [name]` — install an app on every phone in parallel.
- `shot [name]` — screenshot every phone to `~/Pictures/cliscrpy`.
- `url <url> [name]` — open a link or deep link on every phone.
- `clear <package> [name]` — clear an app's data everywhere.
- `run "<cmd>" [name]` — run an adb shell command everywhere.

### Wireless
- Phones are identified by their hardware serial (`ro.boot.serialno`, set by the bootloader, so it stays put even when `ro.serialno` is spoofed), so a phone shows up once whether it's on USB, Wi-Fi or both (USB is preferred for mirroring).
- `pair <ip:port> <code>` — pair over Wi-Fi without a cable (Android 11+).
- `reconnect` — reconnect known phones over Wi-Fi via mDNS or their last known IP.
- `status` shows the link (`usb`, `wifi`, `usb+wifi`).

### Tools
- `doctor` — checks bash, scrcpy, adb, phones, open mirrors and recent log errors.
- `update` and `uninstall [--purge]`.
- Shell completions for bash, zsh and fish (`completion <shell>`), set up by the installer.
- AUR `PKGBUILD` and Homebrew formula in `packaging/`.

### Under the hood
- Mirrors are tracked by PID and matched by exact window title, no regex.
- The registry gains a 4th column (last Wi-Fi IP). v2 registries are migrated automatically.
- Fixed: `adb shell` swallowed the device list, so only the first phone was seen.
- Phones that report a bogus serial (`unknown`) are never merged.
- shellcheck runs in CI.

## 2.4 — 2026-11-28
- macOS support (Homebrew bash, `nohup` fallback, Notification Center).
- Test suite with fake `adb`/`scrcpy`; CI on Linux and macOS.

## 2.3 — 2026-11-28
- `close` waits for scrcpy to exit and force-closes a hung mirror after 3s; `restart` really reopens frozen windows.

## 2.2 — 2026-11-28
- `awake` no longer writes bogus registry entries; `wifi` keeps names; serials handled without regex.
- `record` honors `BITRATE`/`MAX_SIZE` and refuses duplicate windows.
- Logs moved to `~/.local/state/cliscrpy`; `EXTRA_ARGS` supports quotes.
- Clearer errors; safer installer; README and LICENSE.
