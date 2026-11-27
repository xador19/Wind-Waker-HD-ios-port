#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# The Wind Waker HD for iPhone: turns YOUR OWN copy of the game into an app (.ipa) you can sideload.
#
#   ./make_ipa.sh <your game> [options]
#
# <your game> is one of:
#   a Cemu archive (.wua)               needs no keys
#   a disc image (.wud or .wux)         with its disc key (.key, same name, next to it) and the Wii U
#                                       common key (common.key next to it, or --common-key FILE)
#   an extracted game folder            the folder that holds code/, content/ and meta/
# The USA or European release, version 0 (the disc or eShop release, without the update).
#
# options:
#   --disc-key FILE    the disc image's key (default: <image>.key next to it)
#   --common-key FILE  the Wii U common key (default: common.key next to the image)
#   --bundle-id ID     app identifier (default com.example.wwhd; sideloading tools usually replace it)
#   --cpu CPU          the oldest iPhone chip to build for (default apple-a12, the oldest iOS 17 runs on;
#                      apple-a17, apple-a18 ... run a little faster on those phones and newer only)
#   --clean            start over (deletes build/ios-release)
#   --deps FILE        the deps archive (wwhd-deps.tar from this repository's releases, or made with
#                      tools/deps/make_deps_archive.sh): every library from it, no downloads. Without
#                      the option, a wwhd-deps.tar in this folder is used; without either, the libraries
#                      are downloaded from their official sites. The same SHA-256 checks apply either way.
#
# Needs a Mac with Apple silicon, Xcode (from the App Store, opened once) and two tools from Homebrew:
#   brew install cmake ninja
# The first run downloads and builds everything else it needs (about 30-60 minutes); later runs reuse it.
# Nothing from the game is downloaded or stored anywhere but this folder. The .ipa holds code translated
# from YOUR copy of the game, so it is yours alone: do not share it.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

# --- what we accept ------------------------------------------------------------------------------------------------
# code/cking.rpx of the two releases this port is built for (tools/recomp/builds.py)
USA_RPX_SHA256=c4f0ab300542e0bfc462696850534e71db2ad02288a7eb55e5a4cd4062f16153  # 00050000-10143500, v0
EUR_RPX_SHA256=f9f461738949a09481dc1a31c01ad27db813c4c6058fdd7d015624a4146bbf0b  # 00050000-10143600, v0
USA_TITLE=0005000010143500
EUR_TITLE=0005000010143600
VERSION=v0.5.0-ios.1  # shown in the app's log and crash reports

usage() { sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage; exit 2; }
case "$1" in -h|--help) usage; exit 0 ;; esac
game_in="$1"; shift
disc_key=""; common_key=""; bundle_id="com.example.wwhd"; cpu="apple-a12"; clean=0; deps_archive=""
while [ $# -gt 0 ]; do
  case "$1" in
    --disc-key) disc_key="$2"; shift ;;
    --common-key) common_key="$2"; shift ;;
    --bundle-id) bundle_id="$2"; shift ;;
    --cpu) cpu="$2"; shift ;;
    --clean) clean=1 ;;
    --deps) deps_archive="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option $1 (see ./make_ipa.sh --help)" >&2; exit 2 ;;
  esac
  shift
done

WORK="$ROOT/build/ios-release"
LOG="$WORK/logs"
step() { printf '\n== %s\n' "$*"; }
fail() { printf '\nerror: %s\n' "$*" >&2; exit 1; }
# runs a long step quietly into a log file; on failure shows its end
quiet() { local log="$LOG/$1.log"; shift; if ! "$@" > "$log" 2>&1; then tail -30 "$log" >&2; fail "see $log"; fi; }
# only what this folder downloads and builds: never a library from Homebrew or other Mac folders
NO_HOST_LIBS=(-DCMAKE_IGNORE_PREFIX_PATH="/opt/homebrew;/usr/local" -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF)

# --- 1. this Mac ---------------------------------------------------------------------------------------------------
step "1/7 checking this Mac"
[ "$(uname -m)" = arm64 ] || fail "this needs a Mac with Apple silicon"
if ! xcrun --sdk iphoneos --show-sdk-path > /dev/null 2>&1; then
  [ -d /Applications/Xcode.app ] || fail "install Xcode from the App Store and open it once"
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
  xcrun --sdk iphoneos --show-sdk-path > /dev/null 2>&1 || fail "Xcode has no iOS SDK: open Xcode > Settings > Components"
fi
missing=()
for tool in cmake ninja python3 git curl; do command -v "$tool" > /dev/null || missing+=("$tool"); done
[ ${#missing[@]} -eq 0 ] || fail "missing tools: ${missing[*]} (brew install cmake ninja; python3 and git come with Xcode)"
[ -e "$game_in" ] || fail "no such file or folder: $game_in"
[ "$clean" = 0 ] || rm -rf "$WORK"
mkdir -p "$WORK" "$LOG"
echo "Xcode $(xcodebuild -version | head -1 | cut -d' ' -f2), $(cmake --version | head -1)"
# the deps archive: unpacked into deps/, where every later step looks first (tools/deps/fetch.sh, cmake/Deps.cmake)
[ -n "$deps_archive" ] || { [ -f "$ROOT/wwhd-deps.tar" ] && deps_archive="$ROOT/wwhd-deps.tar"; } || true
if [ -n "$deps_archive" ]; then
  [ -f "$deps_archive" ] || fail "no such deps archive: $deps_archive"
  rm -rf "$ROOT/deps" && mkdir -p "$ROOT/deps"
  tar -xf "$deps_archive" -C "$ROOT/deps" --strip-components 1 || fail "$deps_archive is not a deps archive"
  (cd "$ROOT/deps" && shasum -a 256 --check --status SHA256SUMS) || fail "$deps_archive failed its SHA-256 check"
  echo "libraries: from $(basename "$deps_archive") (no downloads)"
else
  echo "libraries: downloaded from their official sites (no deps archive)"
fi

# --- 2. the extractor ----------------------------------------------------------------------------------------------
step "2/7 the game extractor (first time only)"
EXTRACT="$WORK/host/wwhd-extract"
if [ ! -x "$EXTRACT" ]; then
  # it is part of the project's build, which needs some game code to configure: placeholders do
  [ -f "$WORK/gen-stub/table.c" ] || quiet stubgen python3 tools/recomp/stubgen.py "$WORK/gen-stub"
  quiet extractor-configure cmake -S "$ROOT" -B "$WORK/host" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DWWHD_RENDERER=METAL -DWWHD_BUNDLED_DEPS=ON -DWWHD_BUNDLED_ZSTD=ON "${NO_HOST_LIBS[@]}" \
    -DGEN_DIR="$WORK/gen-stub"
  quiet extractor-build ninja -C "$WORK/host" wwhd-extract
fi
echo "ready"

# --- 3. your game --------------------------------------------------------------------------------------------------
step "3/7 checking your game"
if [ -d "$game_in" ]; then
  GAME="$(cd "$game_in" && pwd)"
  [ -f "$GAME/code/cking.rpx" ] || fail "$game_in is not an extracted game (no code/cking.rpx in it)"
else
  GAME="$WORK/game"
  stamp="$WORK/game.from"
  source_id="$(cd "$(dirname "$game_in")" && pwd)/$(basename "$game_in") $(stat -f '%z %m' "$game_in")"
  if [ ! -f "$GAME/code/cking.rpx" ] || [ "$(cat "$stamp" 2>/dev/null)" != "$source_id" ]; then
    rm -rf "$GAME"
    keys=()
    [ -z "$disc_key" ] || keys+=(--disc-key "$disc_key")
    [ -z "$common_key" ] || keys+=(--common-key "$common_key")
    case "$game_in" in
      *.wua|*.WUA)
        echo "extracting the game from the archive (a few minutes)"
        # the USA game, else the European one (an archive can also hold the update and DLC: not used)
        if ! "$EXTRACT" --title "$USA_TITLE" extract "$game_in" "$GAME" > "$LOG/extract.log" 2>&1; then
          rm -rf "$GAME"
          "$EXTRACT" --title "$EUR_TITLE" extract "$game_in" "$GAME" >> "$LOG/extract.log" 2>&1 ||
            fail "this archive holds neither the USA nor the European game, version 0 (see $LOG/extract.log)"
        fi ;;
      *)
        echo "extracting the game from the disc image (a few minutes)"
        if [ ${#keys[@]} -gt 0 ]; then
          quiet extract "$EXTRACT" "${keys[@]}" extract "$game_in" "$GAME"
        else
          quiet extract "$EXTRACT" extract "$game_in" "$GAME"
        fi ;;
    esac
    echo "$source_id" > "$stamp"
  fi
fi
rpx_sha="$(shasum -a 256 "$GAME/code/cking.rpx" | cut -d' ' -f1)"
case "$rpx_sha" in
  "$USA_RPX_SHA256") echo "The Wind Waker HD (USA), version 0" ;;
  "$EUR_RPX_SHA256") echo "The Wind Waker HD (Europe), version 0" ;;
  *) fail "this game's code (code/cking.rpx, SHA-256 $rpx_sha) is not version 0 of the USA or European game.
       The port is built for the disc / eShop release without the update: use a dump of that (an update
       folder or a Japanese copy will not work)" ;;
esac

# --- 4. the game's code, translated --------------------------------------------------------------------------------
step "4/7 translating the game's code to C (a minute or two)"
GEN="$WORK/gen"
if [ "$(cat "$GEN/.from" 2>/dev/null)" != "$rpx_sha" ]; then
  rm -rf "$GEN"
  quiet recomp python3 tools/recomp/recomp.py "$GAME/code/cking.rpx" "$GEN"
  echo "$rpx_sha" > "$GEN/.from"
else
  echo "already done for this game"
fi

# --- 5. libraries for iOS ------------------------------------------------------------------------------------------
step "5/7 libraries for iOS (first time only)"
quiet moltenvk ios/fetch_deps.sh
# SDL3, glslang, zlib, LZ4 and zstd: downloaded (pinned versions, checked) and built with the app
quiet icon ios/make_icon.sh "$GAME"
APP_BUILD="$WORK/app"
echo "setting up the Xcode project (downloads SDL3, glslang, zlib, LZ4, zstd the first time)"
quiet app-configure cmake -S "$ROOT" -B "$APP_BUILD" -G Xcode -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 "${NO_HOST_LIBS[@]}" -DGEN_DIR="$GEN" -DWWHD_IOS_BUNDLE_ID="$bundle_id" \
  -DWWHD_IOS_CPU="$cpu" -DWWHD_VERSION="$VERSION"
echo "ready"

# --- 6. the app ----------------------------------------------------------------------------------------------------
step "6/7 building the app (20-40 minutes the first time)"
quiet app-build xcodebuild -project "$APP_BUILD/wwhd_recomp.xcodeproj" -target wwhd -configuration Release -sdk iphoneos \
  -jobs "$(sysctl -n hw.ncpu)" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
app="$APP_BUILD/Release-iphoneos/wwhd.app"
[ -x "$app/wwhd" ] || fail "the app was not built (see $LOG/app-build.log)"

# --- 7. the .ipa ---------------------------------------------------------------------------------------------------
step "7/7 packing the .ipa"
rm -rf "$WORK/ipa"; mkdir -p "$WORK/ipa/Payload" dist
cp -R "$app" "$WORK/ipa/Payload/"
# no developer signature (the sideloading tool signs it with your Apple ID), but the two memory
# capabilities the app needs are recorded in it (ios/wwhd.entitlements; see BUILDING.md)
quiet adhoc-sign codesign --force --sign - --entitlements ios/wwhd.entitlements "$WORK/ipa/Payload/wwhd.app"
rm -f dist/WindWakerHD.ipa
(cd "$WORK/ipa" && zip -qry "$ROOT/dist/WindWakerHD.ipa" Payload)
cat <<EOF

Done: dist/WindWakerHD.ipa ($(du -h dist/WindWakerHD.ipa | cut -f1))

Next (BUILDING.md has the details):
  1. Install it with Sideloadly or Xcode (it needs a paid Apple developer account: see BUILDING.md).
  2. Copy the game onto the phone: Finder > your iPhone > Files > Wind Waker HD, drag this folder there as "game":
       $GAME
This .ipa contains code translated from your game. Keep it to yourself.
EOF
