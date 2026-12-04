#!/usr/bin/env bash
# cliscrpy test suite — runs against fake adb/scrcpy, never touches real phones or config.
# Usage: tests/run.sh   (needs bash 4.4+; on macOS: brew install bash)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; CLI="$ROOT/cliscrpy"
T="$(mktemp -d)"
cleanup() { pkill -f "window-title Phone-ZzTest" 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$T/bin" "$T/home"
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/cfg" XDG_STATE_HOME="$T/home/state"
export XDG_VIDEOS_DIR="$T/home/vid" XDG_PICTURES_DIR="$T/home/pics"
export FAKE_DEVS="$T/devs" FAKE_NET="$T/net" FAKE_MDNS="$T/mdns" FAKE_LOG="$T/adb.log" PATH="$T/bin:$PATH"
unset HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK I3SOCK
REG="$XDG_CONFIG_HOME/cliscrpy/devices.conf"; CONF="$XDG_CONFIG_HOME/cliscrpy/settings.conf"
STATE="$XDG_STATE_HOME/cliscrpy"

# fake adb
#   $FAKE_DEVS: "transport state model hwid ip [spoofed]" — what `adb devices` sees.
#               hwid is ro.boot.serialno; ro.serialno is hwid, or random when spoofed=spoof
#   $FAKE_NET:  "ip hwid model" — phones reachable with `adb connect ip:port`
#   $FAKE_MDNS: raw `adb mdns services` output
cat > "$T/bin/adb" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$FAKE_LOG"
case "$1" in
  devices) echo "List of devices attached"; awk '{print $1"\t"$2}' "$FAKE_DEVS"; exit ;;
  connect) host=${2%:*}; line=$(awk -v h="$host" '$1==h{print; exit}' "$FAKE_NET" 2>/dev/null)
           [ -z "$line" ] && { echo "failed to connect to $2"; exit 1; }
           set -- $line
           echo "$host:5555 device $3 $2 $1" >> "$FAKE_DEVS"; echo "connected to $host:5555"; exit ;;
  pair)    [ "$3" = 123456 ] && echo "Successfully paired to $2" || echo "Failed: wrong code"; exit ;;
  mdns)    cat "$FAKE_MDNS" 2>/dev/null; exit ;;
  -s)      t="$2"; shift 2 ;;
esac
[ "${1:-}" = shell ] && cat >/dev/null   # like real adb shell: reads (and swallows) stdin
row=$(awk -v t="$t" '$1==t{print; exit}' "$FAKE_DEVS")
model=$(awk '{print $3}' <<<"$row"); hw=$(awk '{print $4}' <<<"$row"); ip=$(awk '{print $5}' <<<"$row")
sn="$hw"; [ "$(awk '{print $6}' <<<"$row")" = spoof ] && sn="RAND$RANDOM"
case "$*" in
  *ro.boot.serialno*) echo "$hw"; echo "$sn"; echo "$model" ;;
  *"ip -f inet"*)     echo "    inet $ip/24 brd" ;;
  tcpip*)             echo "restarting in TCP mode port: 5555" ;;
  "install -r "*)     [ -f "$3" ] && echo "Performing Streamed Install" && echo "Success" || { echo "adb: failed to stat $3"; exit 1; } ;;
  "exec-out screencap -p") printf 'PNGDATA-%s' "$model" ;;
  "shell am start"*)  case "$*" in *broken*) echo "Error: Activity not started, unable to resolve Intent";; *) echo "Starting: Intent";; esac ;;
  "uninstall com.ok"*) echo "Success" ;;
  "uninstall "*)      echo "Failure [DELETE_FAILED_INTERNAL_ERROR]"; exit 1 ;;
  "shell pm path com.ok"*) echo "package:/data/app/base.apk" ;;
  "shell pm path"*)   : ;;
  "shell pm clear com.ok"*) echo "Success" ;;
  "shell pm clear"*)  echo "Failed" ;;
  "shell "*)          s="$*"; echo "out:$model:${s#shell }" ;;
esac
EOF
# fake scrcpy: prints its args and stays alive; FAKE_HANG=1 ignores SIGTERM like a frozen mirror
cat > "$T/bin/scrcpy" <<'EOF'
#!/usr/bin/env bash
[ -n "${FAKE_HANG:-}" ] && trap '' TERM
printf '[%s]\n' "$@"; sleep 30 & wait; sleep 30
EOF
# fake curl: only answers "which tag is the latest release" ($FAKE_TAG)
cat > "$T/bin/curl" <<'EOF'
#!/usr/bin/env bash
case "$*" in *releases/latest*) printf 'https://github.com/nerdcuba/cliscrpy/releases/tag/%s' "$FAKE_TAG"; exit ;; esac
exit 22
EOF
chmod +x "$T/bin/"*

pass=0; fail=0
check() { local d="$1"; shift; if "$@"; then pass=$((pass+1)); echo "  ok   $d"; else fail=$((fail+1)); echo "  FAIL $d"; fi; }
out() { "$CLI" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$2"; }
hasnt() { ! grep -qF -- "$1" <<<"$2"; }
setdevs() { printf '%s\n' "$@" > "$FAKE_DEVS"; }
reset() { : > "$REG"; : > "$FAKE_LOG"; rm -f "$FAKE_NET" "$FAKE_MDNS"; }

echo "cliscrpy tests ($(uname -s), bash $BASH_VERSION)"

echo "· basics"
check "syntax cliscrpy"   bash -n "$CLI"
check "syntax install.sh" bash -n "$ROOT/install.sh"
check "--version"         has "cliscrpy v" "$(out --version)"
check "help lists fleet commands" has "FLEET" "$(out help)"
check "help <command>"    has "cliscrpy install <file.apk> [name]" "$(out help install)"
check "--version needs no config" [ ! -d "$XDG_CONFIG_HOME/cliscrpy" ]

echo "· errors"
: > "$FAKE_DEVS"
check "no phone → clear error" has "No phone connected" "$(out open)"
setdevs "AAA unauthorized ZzTestA HWA 192.168.1.50"
check "unauthorized → USB prompt hint" has "accept the USB debugging prompt" "$(out open)"
setdevs "AAA device ZzTestA HWA 192.168.1.50"
o=$(out stauts); rc=$?
check "typo → unknown command" has "Unknown command or phone: stauts" "$o"
check "typo → exit 1" [ $rc -eq 1 ]

echo "· registry"
reset
o=$(out awake nope off)
check "awake unknown → error" has "'nope' not found" "$o"
check "awake unknown → registry untouched" [ ! -s "$REG" ]
out awake zztesta off >/dev/null
check "awake by model name keys by hardware serial" grep -qx "HWA ZzTestA off -" "$REG"
out rename ZzTestA ZzTest.B >/dev/null
check "rename" grep -qx "HWA ZzTest.B off -" "$REG"
out add 192x168x1x50:5555 ZzTestC >/dev/null; out remove ZzTestC >/dev/null
check "serials are not regex" grep -qx "HWA ZzTest.B off -" "$REG"
check "__names lists registered names" has "ZzTest.B" "$(out __names)"

echo "· migration from v2 registries"
reset
printf '%s\n' "AAA ZzOld off" "192.168.1.50:5555 ZzOld off" "BBB ZzTwo" > "$REG"
setdevs "AAA device ZzTestA HWA 192.168.1.50"
out status >/dev/null
check "IP copy folded into one line with its IP" grep -qx "HWA ZzOld off 192.168.1.50" "$REG"
check "short lines get default columns" grep -qx "BBB ZzTwo on -" "$REG"
check "one line per phone" [ "$(grep -c ZzOld "$REG")" -eq 1 ]

echo "· wireless"
reset
setdevs "AAA device ZzTestA HWA 192.168.1.50"
printf '%s\n' "192.168.1.50 HWA ZzTestA" > "$FAKE_NET"
out scan >/dev/null; out wifi >/dev/null
check "wifi remembers the IP" grep -qx "HWA ZzTestA on 192.168.1.50" "$REG"
o=$(out status)
check "usb + wifi shows the phone once" [ "$(grep -c ZzTestA <<<"$o")" -eq 1 ]
check "status shows both links" has "usb+wifi" "$o"
setdevs "AAA offline ZzTestA HWA 192.168.1.50"
o=$(out reconnect)
check "reconnect uses the last IP" has "ZzTestA reconnected at 192.168.1.50:5555" "$o"
setdevs "AAA offline ZzTestA HWA 192.168.1.50"
printf 'List of discovered mdns services\nadb-HWA-xYz12\t_adb-tls-connect._tcp\t192.168.1.50:41235\n' > "$FAKE_MDNS"
o=$(out reconnect)
check "reconnect prefers mDNS" has "ZzTestA reconnected at 192.168.1.50:41235" "$o"
check "pair: wrong code fails" has "Pairing failed" "$(out pair 192.168.1.50:37000 000000)"
check "pair: success" has "Paired with" "$(out pair 192.168.1.50:37000 123456)"

echo "· mirrors"
reset
setdevs "AAA device ZzTestA HWA 192.168.1.50" "192.168.1.50:5555 device ZzTestA HWA 192.168.1.50"
sed -i.bak -e 's|^MAX_SIZE=.*|MAX_SIZE=1080|' -e 's|^WINDOW_HEIGHT=.*|WINDOW_HEIGHT=900|' -e "s|^EXTRA_ARGS=.*|EXTRA_ARGS='--turn-screen-off --window-x \"1 2\"'|" "$CONF"
o=$(out open); rc=$?; sleep 1
check "open → exit 0" [ $rc -eq 0 ]
check "usb + wifi opens one window" [ "$(grep -c launched <<<"$o")" -eq 1 ]
check "USB link preferred" grep -qx "\[AAA\]" "$STATE/ZzTestA.log"
check "pid file is scrcpy's PID" bash -c "ps -p \$(cat '$STATE/ZzTestA.pid') -o args= | grep -q scrcpy"
check "EXTRA_ARGS keeps quoted arg" grep -qx "\[1 2\]" "$STATE/ZzTestA.log"
check "MAX_SIZE honored" grep -qx "\[--max-size=1080\]" "$STATE/ZzTestA.log"
check "window height set (no black bars)" grep -qx "\[--window-height=900\]" "$STATE/ZzTestA.log"
check "record refuses duplicate window" has "already open" "$(out record ZzTestA)"
check "close" has "ZzTestA closed" "$(out close ZzTestA)"
out record ZzTestA >/dev/null; sleep 1
check "record uses bitrate" grep -qx "\[--video-bit-rate=8M\]" "$STATE/ZzTestA.log"
check "close parses titles, not record paths" [ "$(out close ZzTestA | grep -c closed)" -eq 1 ]
FAKE_HANG=1 out open ZzTestA >/dev/null; sleep 1
check "close force-kills a hung mirror" has "force-closed" "$(out close ZzTestA)"
check "hung mirror is gone" bash -c '! pgrep -f "window-title Phone-ZzTestA( |$)" >/dev/null'
sed -i.bak 's|^AUDIO=.*|AUDIO=on|' "$CONF"
out record ZzTestA >/dev/null; sleep 1
check "record keeps sound with AUDIO=on" bash -c "! grep -q 'no-audio' '$STATE/ZzTestA.log'"
out close ZzTestA >/dev/null; sed -i.bak 's|^AUDIO=.*|AUDIO=off|' "$CONF"
out scan >/dev/null; out open ZzTestA >/dev/null; sleep 1
o=$(out rename ZzTestA ZzTestR); sleep 1
check "rename reopens an open mirror" has "Mirror reopened as Phone-ZzTestR" "$o"
check "renamed mirror closes by its new name" has "ZzTestR closed" "$(out close ZzTestR)"
check "old mirror title is gone" bash -c '! pgrep -f "window-title Phone-ZzTestA( |$)" >/dev/null'
out rename ZzTestR ZzTestA >/dev/null
sed -i.bak "s|^EXTRA_ARGS=.*|EXTRA_ARGS='--window-width=500'|" "$CONF"
out open ZzTestA >/dev/null; sleep 1
check "EXTRA_ARGS window size wins" bash -c "! grep -q 'window-height' '$STATE/ZzTestA.log'"
out close ZzTestA >/dev/null
sed -i.bak -e "s|^EXTRA_ARGS=.*|EXTRA_ARGS=''|" -e 's|^WINDOW_HEIGHT=.*|WINDOW_HEIGHT=0|' "$CONF"
out open ZzTestA >/dev/null; sleep 1
check "WINDOW_HEIGHT=0 lets scrcpy decide" bash -c "! grep -q 'window-height' '$STATE/ZzTestA.log'"
out close ZzTestA >/dev/null

echo "· multiple phones"
reset
setdevs "AAA device ZzTestA HWA 192.168.1.50" "BBB device ZzTestB HWB 192.168.1.51" "CCC device ZzTestC unknown 192.168.1.52" "DDD device ZzTestD unknown 192.168.1.53"
o=$(out status)
check "status lists every phone" [ "$(grep -c ZzTest <<<"$o")" -eq 4 ]
check "bogus serials don't merge phones" bash -c "grep -q CCC <<<'$o' && grep -q DDD <<<'$o'"
reset
setdevs "AAA device ZzTestA HWA 192.168.1.50 spoof"
out scan >/dev/null; out status >/dev/null; out status >/dev/null
check "spoofed ro.serialno: identity stays on the boot serial" grep -qx "HWA ZzTestA on -" "$REG"
check "spoofed ro.serialno: no stray entries" [ "$(wc -l < "$REG" | tr -d ' ')" -eq 1 ]

echo "· fleet"
reset
setdevs "AAA device ZzTestA HWA 192.168.1.50" "BBB device ZzTestB HWB 192.168.1.51"
: > "$T/app.apk"
o=$(out install "$T/app.apk")
check "install on every phone" [ "$(grep -c installed <<<"$o")" -eq 2 ]
o=$(out install "$T/app.apk" zztestb)
check "install filtered by name" [ "$(grep -c installed <<<"$o")" -eq 1 ]
check "install: missing file → usage" has "Usage: cliscrpy install" "$(out install nope.apk)"
o=$(out uninstall-app com.ok.app)
check "uninstall-app on every phone" [ "$(grep -c "uninstalled com.ok.app" <<<"$o")" -eq 2 ]
o=$(out uninstall-app com.missing.app zztesta); rc=$?
check "uninstall-app: missing app reported plainly" has "com.missing.app is not installed" "$o"
check "uninstall-app: failure → exit 1" [ $rc -eq 1 ]
check "uninstall-app filtered by name" [ "$(out uninstall-app com.ok.app zztestb | grep -c uninstalled)" -eq 1 ]
check "uninstall-app rejects bad package names" has "Usage: cliscrpy uninstall-app" "$(out uninstall-app 'a;b')"
out shot >/dev/null
check "shot saves one PNG per phone" [ "$(ls "$XDG_PICTURES_DIR/cliscrpy" | wc -l | tr -d ' ')" -eq 2 ]
check "shot content" grep -q "PNGDATA-ZzTestB" "$XDG_PICTURES_DIR"/cliscrpy/ZzTestB-*.png
o=$(out url "myapp://it's here")
check "url opens on every phone" [ "$(grep -c opened <<<"$o")" -eq 2 ]
check "url is quoted for the phone shell" grep -qF "'myapp://it'\\''s here'" "$FAKE_LOG"
o=$(out url "myapp://broken"); rc=$?
check "url failure reported" has "unable to resolve Intent" "$o"
check "url failure → exit 1" [ $rc -eq 1 ]
check "clear ok" has "cleared com.ok.app" "$(out clear com.ok.app zztesta)"
check "clear rejects bad package names" has "Usage: cliscrpy clear" "$(out clear 'x; rm -rf /')"
o=$(out run "getprop x")
check "run shows each phone's output" bash -c "grep -q 'out:ZzTestA:getprop x' <<<'$o' && grep -q 'out:ZzTestB:getprop x' <<<'$o'"

echo "· tools"
check "doctor" has "phone(s) ready" "$(out doctor)"
printf 'WARN: Could not listen on port 27183, retrying on 27184\nERROR: fresh failure\n' > "$STATE/ZzFresh.log"
echo "WARN: Could not listen on port 27183, retrying on 27184" > "$STATE/ZzWarn.log"; echo "ERROR: old failure" > "$STATE/ZzOld.log"
touch -t 202001010000 "$STATE/ZzOld.log"
o=$(out doctor)
check "doctor reports recent log errors" has "fresh failure" "$o"
check "doctor skips old logs" hasnt "old failure" "$o"
check "doctor ignores scrcpy's own WARN retries" hasnt "ZzWarn" "$o"
rm -f "$STATE/ZzFresh.log" "$STATE/ZzOld.log" "$STATE/ZzWarn.log"
v=$(sed -n 's/^VERSION="\(.*\)"$/\1/p' "$CLI")
check "update: already latest" has "is the latest version" "$(FAKE_TAG="v$v" out update)"
mkdir -p "$T/Cellar/cliscrpy/bin"; cp "$CLI" "$T/Cellar/cliscrpy/bin/cliscrpy"
check "update: Homebrew copy → brew upgrade" has "brew upgrade cliscrpy" "$("$T/Cellar/cliscrpy/bin/cliscrpy" update 2>&1)"
mkdir -p "$HOME/.local/bin"; echo keep > "$HOME/.local/bin/cliscrpy"
check "uninstall: Homebrew copy → brew uninstall" has "brew uninstall cliscrpy" "$("$T/Cellar/cliscrpy/bin/cliscrpy" uninstall </dev/null 2>&1)"
check "uninstall: Homebrew copy leaves ~/.local alone" grep -qx keep "$HOME/.local/bin/cliscrpy"
for sh in bash zsh fish; do
  check "completion $sh" has "cliscrpy __names" "$(out completion $sh)"
done
check "bash completion loads" bash -c "source <('$CLI' completion bash) && complete -p cliscrpy >/dev/null"
mkdir -p "$HOME/.local/bin"; cp "$CLI" "$HOME/.local/bin/cliscrpy"
out uninstall --purge >/dev/null
check "uninstall --purge" bash -c "[ ! -e '$HOME/.local/bin/cliscrpy' ] && [ ! -d '$XDG_CONFIG_HOME/cliscrpy' ]"

echo "passed $pass, failed $fail"; [ $fail -eq 0 ]
