#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Makes the iOS app icon from the game's own icon (game/meta/iconTex.tga, 128x128) with macOS's sips.
#
#   ios/make_icon.sh [game_dir]   (default: game)
#
# Writes ios/local-res (git-ignored: the picture is the game's, like the recompiled code it stays on
# the player's Mac): the iPhone home-screen icons Info.plist names (CFBundleIconFiles AppIcon60x60),
# opaque squares that iOS rounds itself. CMakeLists.txt bundles them when they exist.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
game="${1:-$here/../game}"
src="$game/meta/iconTex.tga"
out="$here/local-res"
[ -f "$src" ] || { echo "$src not found (the extracted game's meta folder)" >&2; exit 1; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out"
# through JPEG: iOS wants icons without an alpha channel (the game's icon is opaque already)
sips -s format jpeg -s formatOptions best "$src" --out "$tmp/icon.jpg" > /dev/null
for spec in "AppIcon60x60@2x.png:120" "AppIcon60x60@3x.png:180"; do
  name="${spec%%:*}" size="${spec##*:}"
  sips -s format png -z "$size" "$size" "$tmp/icon.jpg" --out "$out/$name" > /dev/null
  echo "wrote ios/local-res/$name"
done
