# cliscrpy

**A clean CLI on top of [scrcpy](https://github.com/Genymobile/scrcpy) to mirror and control a whole fleet of Android phones from your Linux desktop.**

![shell](https://img.shields.io/badge/shell-bash-121011?logo=gnubash&logoColor=white)
![scrcpy](https://img.shields.io/badge/powered%20by-scrcpy-3DDC84?logo=android&logoColor=white)
![platform](https://img.shields.io/badge/platform-Linux-333?logo=linux&logoColor=white)
![license](https://img.shields.io/badge/license-MIT-blue)

<p align="center">
  <img src="docs/help.png" alt="cliscrpy help screen" width="720">
</p>

## Why

scrcpy is great, but juggling several phones means remembering serials, retyping flags
and hunting for the right window. cliscrpy wraps it in a single command:

- give each phone a **name** instead of a serial,
- open, close and restart mirrors for **all phones or just one**,
- keep your **settings** (bitrate, resolution, audio, extra flags) in one file,
- go **wireless** and **record** without memorizing scrcpy options.

Every window is titled `Phone-<name>`, so your window manager can place each phone
in the same spot every time.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/nerdcuba/cliscrpy/main/install.sh | bash
```

Or from a clone:

```bash
git clone https://github.com/nerdcuba/cliscrpy.git
cd cliscrpy && ./install.sh
```

This installs `cliscrpy` to `~/.local/bin` and adds a desktop launcher.
Make sure `~/.local/bin` is in your `PATH`.

**Requirements:** `bash` 4+, [`scrcpy`](https://github.com/Genymobile/scrcpy) and `adb`.
If they're missing, cliscrpy detects your package manager (pacman, apt, dnf, zypper,
xbps) and offers to install them.

On each phone, enable **Developer options → USB debugging** and accept the prompt the
first time you plug it in.

## Usage

```bash
cliscrpy                 # open a mirror for every connected phone
cliscrpy pixel7          # open only phones whose name matches "pixel7"
cliscrpy status          # connected phones, state, stay-awake, mirror status
cliscrpy close           # close all mirrors (or: cliscrpy close pixel7)
cliscrpy restart pixel7  # fix a frozen window
```

### Mirroring

| Command | Description |
| --- | --- |
| `open [name]` | Open all phones, or the ones matching `name` (partial, case-insensitive) |
| `close [name]` | Close all mirrors, or the matching ones |
| `restart [name]` | Close and reopen mirrors |
| `status` | Every phone adb sees: name, serial, state, stay-awake, mirror |
| `wifi [name]` | Switch a USB phone to wireless adb, then unplug the cable |
| `record [name]` | Mirror and record to `~/Videos/cliscrpy/<name>-<date>.mp4` |
| `logs <name>` | Last 40 lines of a phone's scrcpy log |

### Devices

| Command | Description |
| --- | --- |
| `scan` | Register connected phones by model name |
| `add <serial> <name>` | Register a phone with a custom name |
| `rename <name> <new>` | Rename a phone (and its window title) |
| `remove <name>` | Unregister a phone |
| `awake <name> on\|off` | Keep the screen on while mirroring |
| `devices` | List registered phones |

### Settings

`cliscrpy config` opens `~/.config/cliscrpy/settings.conf` in `$EDITOR`:

```bash
BITRATE=8M        # video bitrate (e.g. 4M, 8M, 16M)
MAX_SIZE=0        # max resolution (0 = native, e.g. 1080)
AUDIO=off         # forward phone audio to the PC (on/off)
EXTRA_ARGS=""     # any extra scrcpy flags, quotes allowed
```

Run `cliscrpy help <command>` for details on any command.

## Features

- **Named fleet** — a tiny registry (`~/.config/cliscrpy/devices.conf`) maps serials to names.
- **Wireless that keeps its identity** — after `wifi`, the phone keeps its name and stay-awake setting.
- **Smart stay-awake** — if a phone refuses it, cliscrpy turns it off for that phone and reopens the mirror.
- **Per-phone logs** in `~/.local/state/cliscrpy/`.
- **Helpful errors** — unauthorized phones, typos and unknown names are reported clearly.
- **Single bash script**, no dependencies beyond scrcpy and adb.

## Platform

cliscrpy targets **Linux** (it relies on bash 4+, GNU tools and `setsid`).
macOS is not supported.

## License

[MIT](LICENSE) © 2026 @nerdcuba
