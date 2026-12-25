#!/bin/bash
# Installs the ESH font collection for the current user.
#
#   ./install.sh                    display fonts + the iOS-style emoji font
#   ./install.sh --no-emoji         display fonts only
#   ./install.sh --uninstall        remove unchanged files recorded by this installer
#   curl -fsSL https://get.eshayat.com/omarchy-fonts/install.sh | bash
#
# Fonts go to ~/.local/share/fonts, the emoji font to ~/.local/share/fonts/ios-emoji together with a fontconfig
# rule (~/.config/fontconfig/conf.d/01-ios-emoji.conf) that makes it the emoji font everywhere.
set -euo pipefail

REPO_URL="${FONTS_REPO_URL:-https://get.eshayat.com/omarchy-fonts.git}"
FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/fontconfig/conf.d"
EMOJI_DIR="$FONT_DIR/ios-emoji"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-fonts"
DISPLAY_FONTS=(Magilio.ttf PPMondwest.otf Rhastelie.ttf Strange.ttf Stranger.ttf "Sunny Chunk.otf")

mkdir -p "$STATE_DIR"
exec 9<"$STATE_DIR"
flock -x 9

fingerprint() {
  local checksum
  checksum="$(sha256sum < "$1")" || return 1
  printf '%s\n%s\n' "$2" "$checksum"
}

owns_file() {
  local dst="$1" record="$2" current
  [[ -f $dst && ! -L $dst && -f $record ]] || return 1
  current="$(fingerprint "$dst" "$dst")" || return 1
  [[ $current == "$(<"$record")" ]]
}

install_managed() (
  local src="$1" dst="$2" record="$STATE_DIR/${2##*/}" staged="" record_tmp=""
  local replace=0
  if [[ -e $dst || -L $dst ]]; then
    if ! owns_file "$dst" "$record"; then
      printf 'fonts: keeping existing or modified file %s\n' "$dst" >&2
      return 0
    fi
    cmp -s "$src" "$dst" && return 0
    replace=1
  fi

  trap '[[ -z $staged ]] || rm -f -- "$staged"; [[ -z $record_tmp ]] || rm -f -- "$record_tmp"' EXIT
  mkdir -p "$(dirname "$dst")"
  staged="$(mktemp -- "$(dirname "$dst")/.omarchy-fonts.XXXXXX")"
  record_tmp="$(mktemp -- "$STATE_DIR/.record.XXXXXX")"
  install -m 644 -- "$src" "$staged"
  fingerprint "$staged" "$dst" > "$record_tmp"
  if (( replace )); then
    mv -T -- "$staged" "$dst"
  else
    ln -T -- "$staged" "$dst"
  fi
  mv -T -- "$record_tmp" "$record"
  printf 'fonts: installed %s\n' "$dst"
)

uninstall_managed() {
  local dst="$1" record="$STATE_DIR/${1##*/}"
  if owns_file "$dst" "$record"; then
    rm -f -- "$dst" "$record"
  elif [[ -e $dst || -L $dst ]]; then
    printf 'fonts: keeping untracked or modified file %s\n' "$dst" >&2
  fi
}

if [ "${1:-}" = "--uninstall" ]; then
  for f in "${DISPLAY_FONTS[@]}"; do uninstall_managed "$FONT_DIR/$f"; done
  uninstall_managed "$EMOJI_DIR/iOS-Emoji.ttf"
  uninstall_managed "$CONF_DIR/01-ios-emoji.conf"
  fc-cache -f >/dev/null 2>&1 || true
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

for f in "${DISPLAY_FONTS[@]}"; do install_managed "$here/fonts/$f" "$FONT_DIR/$f"; done

if [ "$with_emoji" = 1 ]; then
  install_managed "$here/emoji/iOS-Emoji.ttf" "$EMOJI_DIR/iOS-Emoji.ttf"
  install_managed "$here/emoji/01-ios-emoji.conf" "$CONF_DIR/01-ios-emoji.conf"
fi

if fc-cache -f >/dev/null 2>&1; then
  echo "fonts: font cache refreshed"
fi
