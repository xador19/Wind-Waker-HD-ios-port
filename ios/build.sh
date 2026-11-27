#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Builds the iOS app from your own game, signed for your Apple developer team, and installs it
# (BUILDING.md, "With Xcode"). make_ipa.sh makes the unsigned .ipa instead.
#
#   ios/build.sh --team TEAMID [--game DIR | --wua FILE] [--bundle-id ID] [--cpu CPU] [--install] [--copy-game]
#
#   --team ID       your Apple Developer team ID (Xcode > Settings > Accounts, or developer.apple.com)
#   --bundle-id ID  app identifier, unique to your team (default: com.<team>.wwhd)
#   --game DIR      the extracted game (default: game/; make_ipa.sh leaves it in build/ios-release/game)
#   --wua FILE      extract this Cemu archive into game/ first
#   --cpu CPU       the oldest iPhone chip to build for (default apple-a12; e.g. apple-a20 for that chip)
#   --install       install the app on the connected iPhone / iPad
#   --device ID     the device to use (xcrun devicectl list devices; default: the first available)
#   --copy-game     copy game/ into the app's Documents/game on the device (first time, or after
#                   a new dump; several GB over USB)
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

TEAM="" BUNDLE_ID="" WUA="" GAME="game" CPU="apple-a12" DEVICE="" INSTALL=0 COPY_GAME=0
while [ $# -gt 0 ]; do
  case "$1" in
    --team) TEAM="$2"; shift 2 ;;
    --bundle-id) BUNDLE_ID="$2"; shift 2 ;;
    --wua) WUA="$2"; shift 2 ;;
    --game) GAME="$2"; shift 2 ;;
    --cpu) CPU="$2"; shift 2 ;;
    --device) DEVICE="$2"; shift 2 ;;
    --install) INSTALL=1; shift ;;
    --copy-game) COPY_GAME=1; shift ;;
    *) echo "unknown option $1 (see the top of ios/build.sh)"; exit 2 ;;
  esac
done
[ -n "$TEAM" ] || { echo "--team TEAMID is required (Xcode > Settings > Accounts)"; exit 2; }
BUNDLE_ID="${BUNDLE_ID:-com.$(echo "$TEAM" | tr 'A-Z' 'a-z').wwhd}"

ios/fetch_deps.sh

# 1. the game files: extracted on the Mac with the project's own extractor (a .wua needs no keys)
if [ -n "$WUA" ]; then
  cmake -S . -B build/host -G Ninja -DWWHD_RENDERER=METAL -DCMAKE_BUILD_TYPE=Release \
        -DGEN_DIR="$PWD/build/gen-stub" >/dev/null
  [ -f build/gen-stub/table.c ] || python3 tools/recomp/stubgen.py build/gen-stub
  ninja -C build/host wwhd-extract
  # USA, then Europe
  for title in 0005000010143500 0005000010143600; do
    if build/host/wwhd-extract --title "$title" --progress extract "$WUA" game; then break; fi
  done
fi
[ -f "$GAME/code/cking.rpx" ] || { echo "$GAME/code/cking.rpx missing: pass --game DIR or --wua FILE"; exit 1; }
# the home-screen icon from the game's own icon (stays on this Mac, like the game)
[ -f ios/local-res/AppIcon60x60@3x.png ] || ios/make_icon.sh "$GAME"

# 2. the game code, recompiled to C (stays on this Mac)
if [ ! -f build/gen/table.c ] || [ "$GAME/code/cking.rpx" -nt build/gen/table.c ]; then
  python3 tools/recomp/recomp.py "$GAME/code/cking.rpx" build/gen
fi

# 3. the app, signed for your team. The first time, open build/ios/wwhd_recomp.xcodeproj in Xcode and
# Run the wwhd scheme once: that creates the certificate and the profile with the entitlements
# (xcodebuild -allowProvisioningUpdates reported "No Accounts" while Xcode was signed in)
cmake -S . -B build/ios -G Xcode -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 -DGEN_DIR="$PWD/build/gen" \
      -DWWHD_IOS_BUNDLE_ID="$BUNDLE_ID" -DWWHD_IOS_CPU="$CPU" \
      -DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM="$TEAM" \
      -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGN_STYLE=Automatic
# Run in Xcode: the debugger passes texture write tracking's faults to the app (ios/lldbinit)
SCHEME=build/ios/wwhd_recomp.xcodeproj/xcshareddata/xcschemes/wwhd.xcscheme
grep -q customLLDBInitFile "$SCHEME" ||
  sed -i '' "s|^\(   <LaunchAction\)$|\1\n      customLLDBInitFile = \"$PWD/ios/lldbinit\"|" "$SCHEME"
xcodebuild -project build/ios/wwhd_recomp.xcodeproj -target wwhd -configuration Release \
           -sdk iphoneos -quiet
APP="build/ios/Release-iphoneos/wwhd.app"
echo "built $APP"

# 4. the device
if { [ "$INSTALL" = 1 ] || [ "$COPY_GAME" = 1 ]; } && [ -z "$DEVICE" ]; then
  DEVICE=$(xcrun devicectl list devices --hide-default-columns --columns Identifier --hide-headers \
           --filter "State CONTAINS 'available' OR State CONTAINS 'connected'" 2>/dev/null | head -1 | sed 's/(UDID)//' | tr -d ' ')
  [ -n "$DEVICE" ] || { echo "no device found (USB, unlocked, Developer Mode on; or pass --device ID)"; exit 1; }
fi
if [ "$INSTALL" = 1 ]; then
  xcrun devicectl device install app --device "$DEVICE" "$APP"
fi
if [ "$COPY_GAME" = 1 ]; then
  xcrun devicectl device copy to --device "$DEVICE" --domain-type appDataContainer \
        --domain-identifier "$BUNDLE_ID" --source "$GAME" --destination Documents/game
fi
