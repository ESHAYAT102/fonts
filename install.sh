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

checksum() { sha256sum < "$1"; }

# A record is the installed path followed by the checksums it may have. During an upgrade it lists both the
# old and the new one, so an interrupted run never leaves a file this installer no longer recognises.
owns_file() {
  local dst="$1" record="$2" current recorded
  [[ -f $dst && ! -L $dst && -f $record ]] || return 1
  current="$(checksum "$dst")" || return 1
  { read -r -d '' recorded || true; } < "$record"
  [[ $recorded == "$dst"$'\n'* ]] || return 1
  [[ $'\n'"${recorded#"$dst"$'\n'}"$'\n' == *$'\n'"$current"$'\n'* ]]
}

install_managed() (
  local src="$1" dst="$2" record="$STATE_DIR/${2##*/}" staged="" record_tmp="" old="" new
  if [[ -e $dst || -L $dst ]]; then
    if ! owns_file "$dst" "$record"; then
      printf 'fonts: keeping existing or modified file %s\n' "$dst" >&2
      return 0
    fi
    cmp -s "$src" "$dst" && return 0
    old="$(checksum "$dst")"
  fi

  trap '[[ -z $staged ]] || rm -f -- "$staged"; [[ -z $record_tmp ]] || rm -f -- "$record_tmp"' EXIT
  mkdir -p "$(dirname "$dst")"
  staged="$(mktemp -- "$(dirname "$dst")/.omarchy-fonts.XXXXXX")"
  record_tmp="$(mktemp -- "$STATE_DIR/.record.XXXXXX")"
  install -m 644 -- "$src" "$staged"
  new="$(checksum "$staged")"
  printf '%s\n' "$dst" ${old:+"$old"} "$new" > "$record_tmp"
  mv -T -- "$record_tmp" "$record"
  if [[ -n $old ]]; then
    mv -T -- "$staged" "$dst"
  else
    ln -T -- "$staged" "$dst"
  fi
  printf 'fonts: installed %s\n' "$dst"
)

uninstall_managed() {
  local dst="$1" record="$STATE_DIR/${1##*/}"
  if owns_file "$dst" "$record"; then
    rm -f -- "$dst" "$record"
  elif [[ -e $dst || -L $dst ]]; then
    printf 'fonts: keeping untracked or modified file %s\n' "$dst" >&2
  else
    # already gone: forget it, so a copy the user adds later is not taken for ours
    rm -f -- "$record"
  fi
}

if [ "${1:-}" = "--uninstall" ]; then
  for f in "${DISPLAY_FONTS[@]}"; do uninstall_managed "$FONT_DIR/$f"; done
  uninstall_managed "$EMOJI_DIR/iOS-Emoji.ttf"
  rmdir -- "$EMOJI_DIR" 2>/dev/null || true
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
