#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# Bundles every build dependency (tools/deps/deps.tsv) into one archive for a release of this repository:
#   tools/deps/make_deps_archive.sh            -> dist/wwhd-deps.tar and dist/wwhd-deps.tar.sha256
# Each file is checked against its SHA-256. A build uses the archive first, with no network: put it in the
# project folder (make_ipa.sh unpacks it into deps/) or pass make_ipa.sh --deps FILE. Without it, the build
# downloads the same files from their official URLs and checks the same hashes. The archive and deps/ are
# git-ignored: dependencies never go into the repository's history.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
STAGE="$ROOT/build/deps-archive/wwhd-deps"
rm -rf "$ROOT/build/deps-archive"
mkdir -p "$STAGE" dist
awk -F'\t' '!/^#/ && NF >= 3 { print $1 }' tools/deps/deps.tsv | while read -r NAME; do
  tools/deps/fetch.sh "$NAME" "$STAGE/$NAME"
done
cp tools/deps/deps.tsv "$STAGE/deps.tsv"
(cd "$STAGE" && shasum -a 256 $(awk -F'\t' '!/^#/ && NF >= 3 { print $1 }' deps.tsv) > SHA256SUMS)
tar -cf dist/wwhd-deps.tar -C "$ROOT/build/deps-archive" wwhd-deps
(cd dist && shasum -a 256 wwhd-deps.tar > wwhd-deps.tar.sha256)
rm -rf "$ROOT/build/deps-archive"
echo "Done: dist/wwhd-deps.tar ($(du -h dist/wwhd-deps.tar | cut -f1)), SHA-256 $(cut -d' ' -f1 dist/wwhd-deps.tar.sha256)"
