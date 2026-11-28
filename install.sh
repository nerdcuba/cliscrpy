#!/usr/bin/env bash
# cliscrpy installer — by @nerdcuba · MIT License
set -e
BIN="$HOME/.local/bin"; APP="$HOME/.local/share/applications"
ICONS="$HOME/.local/share/icons/hicolor/scalable/apps"
URL="https://raw.githubusercontent.com/nerdcuba/cliscrpy/main/cliscrpy"
mkdir -p "$BIN"

# Use the local copy only when running from a checkout of this repo.
# With `curl ... | bash`, $0 is "bash", so never trust whatever "cliscrpy" sits in the current dir.
SELF=""
case "$0" in */install.sh|install.sh) SELF="$(cd "$(dirname "$0")" 2>/dev/null && pwd)/cliscrpy";; esac
if [ -n "$SELF" ] && [ -f "$SELF" ] && head -n 3 "$SELF" | grep -q '^# cliscrpy'; then
  cp "$SELF" "$BIN/cliscrpy"
else
  curl -fsSL "$URL" -o "$BIN/cliscrpy"
fi
chmod +x "$BIN/cliscrpy"

# macOS has no .desktop launchers: stop here
if [ "$(uname -s)" = Darwin ]; then
  echo "✔ cliscrpy installed to $BIN/cliscrpy"
  case ":$PATH:" in *":$BIN:"*) ;; *) echo "! Add to PATH:  export PATH=\"$BIN:\$PATH\"";; esac
  bash -c '[ "${BASH_VERSINFO[0]}" -ge 5 ]' 2>/dev/null || [ -x /opt/homebrew/bin/bash ] || [ -x /usr/local/bin/bash ] || \
    echo "! cliscrpy needs a newer bash:  brew install bash"
  echo "  Run: cliscrpy help"; exit 0
fi

# Ship our own icon so the launcher never depends on the icon theme
mkdir -p "$APP" "$ICONS"
cat > "$ICONS/cliscrpy.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <rect x="16" y="4" width="32" height="56" rx="6" fill="#2b2b33"/>
  <rect x="20" y="10" width="24" height="40" rx="2" fill="#3ddc84"/>
  <path d="M27 22 L37 30 L27 38 Z" fill="#2b2b33"/>
  <circle cx="32" cy="55" r="2.5" fill="#9a9aa6"/>
</svg>
SVG
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

cat > "$APP/cliscrpy.desktop" <<D
[Desktop Entry]
Name=cliscrpy
Comment=Mirror and control your Android phones
Exec=$BIN/cliscrpy
Icon=cliscrpy
Type=Application
Terminal=false
Categories=Utility;
D
echo "✔ cliscrpy installed to $BIN/cliscrpy"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "! Add to PATH:  export PATH=\"$BIN:\$PATH\"";; esac
echo "  Run: cliscrpy help"
