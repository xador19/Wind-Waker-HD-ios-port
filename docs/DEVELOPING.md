# Developing Wind Waker HD for iPhone

Notes for coders who want to change or fix the iPhone port. Players want [BUILDING.md](../BUILDING.md) instead.
Everything that isn't iPhone-specific is ZeldaWWHDRecomp's: its own documentation is in this folder
([how-it-works.md](how-it-works.md), [vulkan.md](vulkan.md), [performance.md](performance.md), the mod SDK) and its
README is [ZeldaWWHDRecomp-README.md](ZeldaWWHDRecomp-README.md).

The iPhone code is ordinary C++, Objective-C++ and CMake. It lives in `ios/` and behind `#ifdef WWHD_IOS` (set by CMake
for iOS builds), so the other platforms build exactly as before.

## How the pieces fit

```
your game ──▶ wwhd-extract ──▶ game/code/cking.rpx ──▶ tools/recomp/recomp.py ──▶ gen/*.c ─┐  (the game's code as C;
                                                                                         │   never committed)
runtime/ (Cafe OS libraries, GX2, Vulkan renderer, overlay, mods) ──────────────────────┤
runtime/src/platform/*_ios*, touch_controls.* (the iPhone shell) ────────────────────────┼──▶ Xcode ──▶ the app
MoltenVK, SDL3, glslang, zlib, LZ4, zstd (tools/deps/deps.tsv, pinned) ─────────────────┘
```

1. **Translation.** `tools/recomp/recomp.py` turns the PowerPC code of `cking.rpx` into C (`gen/code_*.c`, a dispatch
   table, the imports). It's machine output, not meant to be read. Guest memory is a 4 GB block at a fixed host
   address (`PPC_MEM_BASE` in `runtime/include/ppc.h`), so every load and store is a byte-swapped host access.
2. **Runtime.** `runtime/` reimplements what the game calls in the Wii U's OS (`runtime/src/hle`), its graphics library
   GX2 (`runtime/src/gx2`) and audio, and adds the renderers, the settings overlay and the mod system.
3. **Graphics.** On iOS, the Vulkan renderer (`runtime/src/gfx/vulkan`) with the SDL3 host, the same combination as
   Android. MoltenVK is linked statically into the app; SDL finds its `vkGetInstanceProcAddr` in the executable.
4. **App.** One SDL window; the iPhone-specific parts are listed below.

## Where things live (iPhone)

| Path | What it is |
|---|---|
| `make_ipa.sh` | The player's one command: extractor, game check by SHA-256, translation, libraries, Xcode build, unsigned `.ipa`. |
| `ios/build.sh` | The developer's command: the same build signed for a team, installed with `devicectl`. |
| `ios/iOS.cmake`, `CMakeLists.txt` (`if(IOS)` blocks) | Vulkan-only + SDL host, bundled dependencies, MoltenVK as `Vulkan::Vulkan`, app bundle, `-mcpu` (`WWHD_IOS_CPU`). |
| `ios/Info.plist.in`, `ios/wwhd.entitlements` | Orientations, Files-app sharing, controllers, ProMotion (`CADisableMinimumFrameDurationOnPhone`), Game Mode; extended virtual addressing and the increased memory limit. |
| `ios/fetch_deps.sh`, `ios/make_icon.sh`, `ios/lldbinit` | MoltenVK (checked), the icon from the player's game, the debugger settings for Run in Xcode. |
| `tools/deps/deps.tsv`, `fetch.sh`, `make_deps_archive.sh`, `cmake/Deps.cmake` | Every build download with its exact version and SHA-256; the deps archive (`wwhd-deps.tar`), used first when it's in `deps/`, with no network. A new dependency goes in `deps.tsv` and is fetched through `wwhd_dep()` or `fetch.sh`. |
| `runtime/src/platform/https_off.cpp` | The iOS app's download function: it refuses. The Mods menu hides its download parts on iOS (`overlay/extensions.cpp`), and the story system is off (`mods/traversal_settings.cpp`). |
| `runtime/include/ppc.h` | `PPC_MEM_BASE` for iOS: 480 GB (`0x7800000000`), see "Memory" below. |
| `runtime/src/core.cpp` (`mem::init`) | Reserves guest memory with `vm_allocate`; on failure logs the address space, what holds the range and where 4 GB would fit. |
| `runtime/src/main.cpp` | The Documents folder as the working and user folder, `env.txt`, iOS defaults (60 fps). |
| `runtime/src/platform/app_background.h`, `interp.cpp` | The game thread waits at its frame boundary while the app is in the background (iOS refuses GPU work there). |
| `runtime/src/gfx/vulkan/backend.cpp` | One window, the lifecycle watch, no presents in the background, triple buffering on iOS. |
| `runtime/src/platform/display_rate.cpp`, `display_rate_ios.mm` | The refresh rate SDL reports, and a display link asking ProMotion for 120 Hz when 120 fps is chosen. |
| `runtime/src/platform/screen_layout_ios.mm` | Landscape / portrait, the iPhone Duo's hinge (`UIHingeInteraction`) and fold (`UIViewReservedRegion`), where the game and the controls go. |
| `runtime/src/gfx/display_modes.cpp` (`set_picture_area`) | The part of the window the game picture is fitted into (portrait: above the fold). |
| `runtime/src/platform/touch_controls.cpp`, `touch_pad.cpp` | The on-screen controls (drawn with Dear ImGui, Android's layout) feeding a virtual SDL gamepad. |
| `runtime/src/overlay/overlay.cpp` | Draws the touch controls, the touch layout of the settings, the *Screen* setting, iOS defaults. |
| `runtime/src/input_map.cpp` | The *Automatic* face-button preset as the iOS default. |

## Game-specific hooks

The port doesn't patch the game's binary. ZeldaWWHDRecomp's recompiler replaces chosen game functions with runtime
code at translation time:

- `tools/recomp/hooks.txt` and `hooks_*.txt` list addresses, one per line, in the USA game's numbering
  (`tools/recomp/builds/eu.json` maps them for the European game). For a listed function, the translated `f_ADDR`
  calls `hook_ADDR` in the runtime instead. A line `@ADDR` is an instruction-level hook: `site_ADDR(c)` runs just
  before the instruction at that address.
- The imported Cafe OS functions (`gen/imports.c`) are bound to the runtime's implementations in `runtime/src/hle`
  and `runtime/src/gx2`.
- Code mods (`--mod-hooks`, docs/mod-sdk-v2.md) aren't available on iOS: they need a compiler on the device.

The iPhone port adds **no hooks** of its own. Its one change in the game loop is the background wait, at the frame
boundary in `runtime/src/interp.cpp` that save states already use. Changing or adding hooks means reading the game's
PowerPC code, the same skills as for Cemu graphic packs; the address maps and `tools/ppcdis.py` help.

## Memory

The guest's 4 GB live at one fixed address that is compiled into all of the translated code. On iOS that needs the
*extended virtual addressing* entitlement. On the iPhone Duo (iOS 27.1) the app's address space ends at 512 GB and the
system reserves 64 to 448 GB, so the block sits at 480 GB. `mem::init` logs the address space and the holder of the
range when the reservation fails (`[mem]` lines). Another device that lays memory out differently needs another
address, which means retranslating nothing but recompiling everything (`ppc.h` is in every file).

## Debug switches

Put them in `env.txt` in the app's folder, one `NAME=value` per line, then restart the app. The log is
`captures/wwhd.log` (on by default on iOS). ZeldaWWHDRecomp's README lists many more `WWHD_` options.

| Setting | What it does |
|---|---|
| `WWHD_VK_STATS=1` | Twice a second: frame times, render-thread CPU, waits for the GPU and the screen (`[prof]`, `[vulkan waits]`). |
| `WWHD_VK_GPU_TIMESTAMPS=1` | GPU submission intervals. |
| `WWHD_VK_RECORD_WORKER=1` / `0` | Record Vulkan commands on a second thread, or not (the default is off). |
| `WWHD_INTERP=1`, `WWHD_INTERP_FPS=120` | Start with frame interpolation at that rate. |
| `WWHD_RES_SCALE=1.5` | Internal resolution. |
| `WWHD_ASPECT=16:9` | Aspect ratio (`window` fills the screen). |
| `WWHD_PRO_CONTROLLER=1` | Force Pro Controller mode. |
| `WWHD_LOG_FILE=0` | No log file. |

Log tags worth knowing: `[display]` (refresh rate, orientation, layout, the hinge), `[ios]` (background and
foreground), `[mem]` (the guest memory reservation), `[input]` (controllers and the touch pad), `[interp]` (frame
interpolation and pacing).

## Working on the port

- Build and install a signed development build: `ios/build.sh --team TEAMID --game DIR --install` (BUILDING.md, "With
  Xcode"). Later builds only recompile what changed; a change to `ppc.h` recompiles the whole game.
- Read the phone's log without Finder:
  `xcrun devicectl device copy from --device DEVICE --domain-type appDataContainer --domain-identifier BUNDLE_ID --source Documents/captures/wwhd.log --destination wwhd.log`
- Running from Xcode stops on `EXC_BAD_ACCESS` in guest code unless the scheme uses `ios/lldbinit` (`ios/build.sh`
  adds it): the renderer write-protects guest pages to notice texture changes and handles the faults itself.
- There's no simulator build: MoltenVK's static library is for devices only.
- Merging a newer ZeldaWWHDRecomp: merge, then regenerate `gen` with the new `recomp.py`, since the runtime and the
  translated code must come from the same version. The iOS parts have merged cleanly so far because they're small
  and behind `WWHD_IOS`.
