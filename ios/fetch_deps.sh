#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# MoltenVK for iOS (Khronos' release: static xcframework and the Vulkan headers) into ios/deps, checked
# against its SHA-256 (tools/deps/deps.tsv; from the deps archive when it's there). SDL3, glslang, zlib,
# LZ4 and zstd are built from pinned, checksummed sources by CMake (WWHD_BUNDLED_DEPS, cmake/Deps.cmake).
set -euo pipefail
cd "$(dirname "$0")"
MOLTENVK_VERSION=v1.4.2  # name and SHA-256: tools/deps/deps.tsv
if [ -f deps/MoltenVK/MoltenVK/static/MoltenVK.xcframework/ios-arm64/libMoltenVK.a ]; then
  echo "MoltenVK already in ios/deps"; exit 0
fi
../tools/deps/fetch.sh moltenvk-1.4.2-ios.tar deps/MoltenVK-ios.tar  # the deps archive first, else the release URL
tar -xf deps/MoltenVK-ios.tar -C deps
rm deps/MoltenVK-ios.tar
echo "MoltenVK ${MOLTENVK_VERSION} in ios/deps/MoltenVK"
