# Notices

## What this repository contains

Source code and build scripts only. **No part of The Wind Waker HD is included:** no disc image, archive, executable,
game code, models, textures, audio, logos or other assets. `make_ipa.sh` reads the player's own copy of the game on
their own Mac. The address maps and hook lists in `tools/recomp` and `runtime/` are ZeldaWWHDRecomp's own notes about
where things are in the game's program, not data copied from it.

The home screen icon is made on the player's Mac from their own copy (`ios/make_icon.sh`, written to the git-ignored
`ios/local-res`) and is never committed. The 3D models and pictures under `examples/` and the Android icon under
`android/` are original work made for ZeldaWWHDRecomp (see the `ASSETS.md` files next to them and
`android/icon/README.md`), under its licence.

A built `.ipa` contains code translated from the player's copy of the game. It is for that player alone and must not be
shared.

## Licenses

| Part | License | Where |
|---|---|---|
| ZeldaWWHDRecomp (recompiler, runtime, renderers, tools) | MPL-2.0 | [LICENSE](LICENSE) |
| iOS port added here (`ios/`, `make_ipa.sh`, `runtime/src/platform/*_ios.*`, `touch_controls.*`, `app_background.h` and the `WWHD_IOS` parts of other files) | MPL-2.0 | [LICENSE](LICENSE) |
| Cemu's GPU address library and shader decompiler, vendored | MPL-2.0 | `runtime/third_party/cemu/LICENSE.txt` |
| Dear ImGui, vendored | MIT | `runtime/third_party/imgui/LICENSE.txt` |
| ImGuizmo, vendored | MIT | `runtime/third_party/imguizmo/LICENSE` |
| {fmt}, vendored | MIT | `runtime/third_party/fmt/LICENSE` |
| stb, vendored | MIT or public domain | `runtime/third_party/stb/LICENSE` |
| xxHash, vendored | BSD-2-Clause | `runtime/third_party/xxhash/LICENSE` |
| metal-cpp, vendored (macOS build only, not in the iPhone app) | Apache-2.0 | `runtime/third_party/metal-cpp/LICENSE.txt` |
| [MoltenVK](https://github.com/KhronosGroup/MoltenVK) 1.4.2, downloaded by `ios/fetch_deps.sh` | Apache-2.0 | its release |
| [SDL](https://github.com/libsdl-org/SDL) 3.4.18, downloaded at build time | Zlib | its source |
| [glslang](https://github.com/KhronosGroup/glslang) 16.0.0, downloaded at build time | BSD-3-Clause and others | its source |
| [zlib](https://github.com/madler/zlib) 1.3.1, downloaded at build time | Zlib | its source |
| [LZ4](https://github.com/lz4/lz4) 1.10.0, downloaded at build time | BSD-2-Clause | its source |
| [zstd](https://github.com/facebook/zstd) 1.5.7, downloaded at build time | BSD-3-Clause | its source |

Every download is pinned to an exact version or commit and checked against its SHA-256, all listed in
`tools/deps/deps.tsv` (used by `tools/deps/fetch.sh`, `cmake/Deps.cmake` and `tools/android/prepare_python.py`).
`tools/deps/make_deps_archive.sh` bundles them into `wwhd-deps.tar`; each file in it keeps its own licence. The
libraries for other platforms in that list: OpenXR SDK headers (Apache-2.0), cgltf (MIT), libadrenotools and
liblinkernsbypass (BSD-2-Clause), CPython for Android (PSF License).

**The iPhone app downloads nothing while it runs.** On iOS the download code is replaced by one that refuses
(`runtime/src/platform/https_off.cpp`), and the online mod list and the story system are off. On other platforms the
mod list has no built-in address: it's off until the player enters one.

**No GPL code** goes into the iPhone app, so a built app stays under the MPL-2.0 with the licences above for its
libraries. The only GPL-family text in this repository is an LGPL-2.1 notice for the Linux AppImage's runtime
(`tools/release/appimage-runtime-licenses/`), which the iPhone build doesn't use.

Under the MPL-2.0, the source of any changed file must stay available under the MPL-2.0; this repository is that
source for the iOS port.

## Trademarks

The Legend of Zelda and The Wind Waker are trademarks of Nintendo. Wii U is a trademark of Nintendo. iPhone and Xcode
are trademarks of Apple Inc. This project isn't affiliated with or endorsed by Nintendo or Apple.
