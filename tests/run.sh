#!/usr/bin/env bash
# cliscrpy test suite — runs against fake adb/scrcpy, never touches real phones or config.
# Usage: tests/run.sh   (needs bash 4.4+; on macOS: brew install bash)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; CLI="$ROOT/cliscrpy"
T="$(mktemp -d)"; trap 'pkill -f "window-title Phone-ZzTest" 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home"
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/cfg" XDG_STATE_HOME="$T/home/state" XDG_VIDEOS_DIR="$T/home/vid"
export FAKE_DEVS="$T/devs" PATH="$T/bin:$PATH"
REG="$XDG_CONFIG_HOME/cliscrpy/devices.conf"; CONF="$XDG_CONFIG_HOME/cliscrpy/settings.conf"

# fake adb: devices come from $FAKE_DEVS ("serial state model" per line)
cat > "$T/bin/adb" <<'EOF'
#!/usr/bin/env bash
F="$FAKE_DEVS"
case "$1" in
  devices) echo "List of devices attached"; awk '{print $1"\t"$2}' "$F"; exit;;
  connect) m=$(awk 'NR==1{print $3}' "$F"); echo "$2 device $m" >> "$F"; echo "connected to $2"; exit;;
  -s) s="$2"; shift 2
      case "$*" in *getprop*) awk -v s="$s" '$1==s{print $3}' "$F";; *"ip -f"*) echo "    inet 192.168.1.50/24 brd";; esac;;
esac
EOF
# fake scrcpy: prints its args and stays alive; FAKE_HANG=1 ignores SIGTERM like a frozen mirror
cat > "$T/bin/scrcpy" <<'EOF'
#!/usr/bin/env bash
[ -n "${FAKE_HANG:-}" ] && trap '' TERM
printf '[%s]\n' "$@"; sleep 30 & wait; sleep 30
EOF
chmod +x "$T/bin/"*

pass=0; fail=0
check(){ local d="$1"; shift; if "$@"; then pass=$((pass+1)); echo "  ok   $d"; else fail=$((fail+1)); echo "  FAIL $d"; fi; }
out(){ "$CLI" "$@" 2>&1; }
has(){ grep -qF -- "$1" <<<"$2"; }
setdevs(){ printf '%s\n' "$@" > "$FAKE_DEVS"; }

echo "cliscrpy tests ($(uname -s), bash $BASH_VERSION)"
check "syntax cliscrpy"   bash -n "$CLI"
check "syntax install.sh" bash -n "$ROOT/install.sh"
check "--version"         has "cliscrpy v" "$(out --version)"
check "help"              has "MIRRORING" "$(out help)"

: > "$FAKE_DEVS"
o=$(out open); check "no phone → clear error" has "No phone connected" "$o"
setdevs "AAA unauthorized ZzTestA"
check "unauthorized → USB prompt hint" has "accept the USB debugging prompt" "$(out open)"

setdevs "AAA device ZzTestA"
o=$(out stauts); rc=$?
check "typo → unknown command" has "Unknown command or phone: stauts" "$o"
check "typo → exit 1" [ $rc -eq 1 ]
o=$(out awake nope off)
check "awake unknown → error" has "'nope' not found" "$o"
check "awake unknown → registry untouched" [ ! -s "$REG" ]
out awake zztesta off >/dev/null
check "awake by model name" grep -qx "AAA ZzTestA off" "$REG"

out rename ZzTestA ZzTest.B >/dev/null
out wifi >/dev/null
check "wifi keeps name + awake" grep -qx "192.168.1.50:5555 ZzTest.B off" "$REG"
out add 192x168x1x50:5555 ZzTestC >/dev/null; out remove ZzTestC >/dev/null
check "serials are not regex" grep -qx "192.168.1.50:5555 ZzTest.B off" "$REG"

setdevs "AAA device ZzTestA"; : > "$REG"
sed -i.bak -e 's|^MAX_SIZE=.*|MAX_SIZE=1080|' -e "s|^EXTRA_ARGS=.*|EXTRA_ARGS='--turn-screen-off --window-x \"1 2\"'|" "$CONF"
o=$(out open); rc=$?; sleep 1
check "open → launched, exit 0" [ $rc -eq 0 ]
log="$XDG_STATE_HOME/cliscrpy/ZzTestA.log"
check "logs in XDG_STATE_HOME" [ -f "$log" ]
check "EXTRA_ARGS keeps quoted arg" grep -qx "\[1 2\]" "$log"
check "MAX_SIZE honored" grep -qx "\[--max-size=1080\]" "$log"
check "record refuses duplicate window" has "already open" "$(out record ZzTestA)"
check "close" has "ZzTestA closed" "$(out close ZzTestA)"
out record ZzTestA >/dev/null; sleep 1
check "record uses bitrate" grep -qx "\[--video-bit-rate=8M\]" "$log"
check "close parses titles, not record paths" [ "$(out close ZzTestA | grep -c closed)" -eq 1 ]

FAKE_HANG=1 out open ZzTestA >/dev/null; sleep 1
check "close force-kills a hung mirror" has "force-closed" "$(out close ZzTestA)"
check "hung mirror is gone" bash -c '! pgrep -f "window-title Phone-ZzTestA( |$)" >/dev/null'

echo "passed $pass, failed $fail"; [ $fail -eq 0 ]
