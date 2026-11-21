#!/bin/bash
# Installs the ESH font collection for the current user.
#
#   ./install.sh                    display fonts + the iOS-style emoji font
#   ./install.sh --no-emoji         display fonts only
#   ./install.sh --uninstall        remove everything this script installed
#   curl -fsSL https://gitlab.eshayat.com/eshayat/omarchy-fonts/-/raw/main/install.sh | bash
#
# Fonts go to ~/.local/share/fonts, the emoji font to ~/.local/share/fonts/ios-emoji together with a fontconfig
# rule (~/.config/fontconfig/conf.d/01-ios-emoji.conf) that makes it the emoji font everywhere.
set -euo pipefail

REPO_URL="${FONTS_REPO_URL:-https://gitlab.eshayat.com/eshayat/omarchy-fonts.git}"
FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fontconfig/conf.d"
EMOJI_DIR="$FONT_DIR/ios-emoji"
DISPLAY_FONTS=(Magilio.ttf PPMondwest.otf Rhastelie.ttf Strange.ttf Stranger.ttf "Sunny Chunk.otf")

if [ "${1:-}" = "--uninstall" ]; then
  for f in "${DISPLAY_FONTS[@]}"; do rm -f "$FONT_DIR/$f"; done
  rm -rf "$EMOJI_DIR"
  rm -f "$CONF_DIR/01-ios-emoji.conf"
  fc-cache -f >/dev/null 2>&1 || true
  echo "fonts: removed"
  exit 0
fi
with_emoji=1
[ "${1:-}" = "--no-emoji" ] && with_emoji=0

# the files: from this checkout, or a fresh shallow clone when run through curl | bash
here=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -d "$(dirname "${BASH_SOURCE[0]}")/fonts" ]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  command -v git >/dev/null 2>&1 || { echo "fonts: git is needed to fetch the fonts" >&2; exit 1; }
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  git clone -q --depth 1 "$REPO_URL" "$tmp/fonts"
  here="$tmp/fonts"
fi

mkdir -p "$FONT_DIR"
for f in "${DISPLAY_FONTS[@]}"; do install -Dm644 "$here/fonts/$f" "$FONT_DIR/$f"; done
echo "fonts: installed ${#DISPLAY_FONTS[@]} display fonts to $FONT_DIR"

if [ "$with_emoji" = 1 ]; then
  install -Dm644 "$here/emoji/iOS-Emoji.ttf" "$EMOJI_DIR/iOS-Emoji.ttf"
  install -Dm644 "$here/emoji/01-ios-emoji.conf" "$CONF_DIR/01-ios-emoji.conf"
  echo "fonts: installed the iOS emoji font and its fontconfig rule"
fi

fc-cache -f >/dev/null 2>&1 || true
echo "fonts: font cache refreshed"
