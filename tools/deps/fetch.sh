#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# tools/deps/fetch.sh NAME DEST: puts the dependency NAME (tools/deps/deps.tsv) at DEST, checked against
# its SHA-256. It takes the copy in the deps archive's folder first (WWHD_DEPS_DIR, default deps/ in the
# project) and uses no network then; only without it does it download the official URL.
set -euo pipefail
[ $# -eq 2 ] || { echo "usage: $0 NAME DEST" >&2; exit 2; }
NAME=$1
DEST=$2
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEPS_DIR=${WWHD_DEPS_DIR:-$ROOT/deps}
LINE=$(awk -F'\t' -v n="$NAME" '$1 == n { print; exit }' "$ROOT/tools/deps/deps.tsv")
[ -n "$LINE" ] || { echo "$NAME is not in tools/deps/deps.tsv" >&2; exit 1; }
SHA=$(printf '%s\n' "$LINE" | cut -f2)
URL=$(printf '%s\n' "$LINE" | cut -f3)
check() { [ "$(shasum -a 256 "$1" | cut -d' ' -f1)" = "$SHA" ]; }
mkdir -p "$(dirname "$DEST")"
if [ -f "$DEPS_DIR/$NAME" ]; then
  check "$DEPS_DIR/$NAME" || { echo "$DEPS_DIR/$NAME does not match its SHA-256: replace the deps archive" >&2; exit 1; }
  [ "$DEPS_DIR/$NAME" -ef "$DEST" ] || cp "$DEPS_DIR/$NAME" "$DEST"
  echo "$NAME: from the deps archive"
  exit 0
fi
curl -fL --progress-bar -o "$DEST.part" "$URL"
if ! check "$DEST.part"; then
  rm -f "$DEST.part"
  echo "the download of $NAME did not match its SHA-256" >&2
  exit 1
fi
mv "$DEST.part" "$DEST"
echo "$NAME: downloaded and checked"
