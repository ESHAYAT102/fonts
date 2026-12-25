# omarchy-fonts

ESH's personal font collection, installed per user.

| Font | File | Use |
|---|---|---|
| Magilio | `fonts/Magilio.ttf` | display |
| PP Mondwest | `fonts/PPMondwest.otf` | display |
| Rhastelie | `fonts/Rhastelie.ttf` | display / script |
| Stranger Things | `fonts/Strange.ttf` | display |
| Stranger Things Outlined | `fonts/Stranger.ttf` | display |
| Sunny Chunk (demo) | `fonts/Sunny Chunk.otf` | display |
| Apple MFFM Color Emoji | `emoji/iOS-Emoji.ttf` | colour emoji that looks like iOS |

`emoji/01-ios-emoji.conf` is the fontconfig rule that makes the iOS emoji font win over Noto, Twemoji, Segoe UI Emoji
and the other emoji families, so every app shows the same emoji as an iPhone.

## Install

```bash
curl -fsSL https://get.eshayat.com/omarchy-fonts/install.sh | bash
```

or from a checkout:

```bash
git clone https://get.eshayat.com/omarchy-fonts.git && cd omarchy-fonts && ./install.sh
```

Options: `--no-emoji` installs only the display fonts. `--uninstall` removes unchanged files recorded
by the installer. Pre-existing files, modified files, and files from older installers without a record
are kept.

Fonts land in `~/.local/share/fonts`, the emoji font in `~/.local/share/fonts/ios-emoji`, the rule in
`~/.config/fontconfig/conf.d/01-ios-emoji.conf`, and the font cache is refreshed.

## Licences

These are fonts collected from different places; each one keeps its own licence, and none of them is covered by this
repository's tooling. In particular the iOS emoji font is Apple's artwork, PP Mondwest (Pangram Pangram) and
Stranger Things are free for personal use only, and Sunny Chunk is the demo release. This repository is for personal use;
do not make it public or redistribute it.
