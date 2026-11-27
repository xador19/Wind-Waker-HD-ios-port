# Wind Waker HD for iPhone: The Wind Waker HD, recompiled

> **Unofficial.** A fan project, not affiliated with, endorsed by or connected to Nintendo or Apple.

A native iPhone port of **The Legend of Zelda: The Wind Waker HD** (Wii U, USA or Europe), built on
[ZeldaWWHDRecomp](https://github.com/ZeldaWWHDRecomp/ZeldaWWHDRecomp). The game's PowerPC code is translated to C ahead
of time and compiled into a real iOS app, with no emulator and no JIT at runtime. On top of that it runs at **60 or 120
frames per second**, fills the whole screen, has **touch controls**, **controller support**, a **portrait layout** that
splits at the iPhone Duo's fold, and the port's in-game **settings**.

> **This is a hobby project, released as is.** It was built and tested on one iPhone (an iPhone Duo). It may not work
> on yours, and there's no guaranteed support. Claude built it with xador19, and it's shared because a lot of work went
> into it and it's cool that it exists. Issues and pull requests are welcome, but answers may be slow.

**No game files are included or downloaded by anything here.** You build the app yourself from **your own copy** of the
game. The resulting `.ipa` contains code translated from that copy, so it's yours alone. Please don't share it.

**Not shared here, and not answered in issues:** game files, game code, ROMs or disc images, keys (disc or common
keys), title keys, or a built `.ipa`. Requests for them are closed. Get your copy from your own Wii U.

**The app downloads nothing while it runs**: no mod list, no mods, no updates. All downloads happen once, on your
Mac, while building: libraries pinned to exact versions and checked against their SHA-256 (see
[Building offline](#building-offline)).

## What you get

- **Native speed.** The game runs as compiled ARM code. Its graphics go through ZeldaWWHDRecomp's Vulkan renderer on
  Apple's Metal (through [MoltenVK](https://github.com/KhronosGroup/MoltenVK)).
- **60 or 120 fps** by frame interpolation: the game logic keeps its original 30 steps a second, and the renderer draws
  the moments in between. 120 fps uses ProMotion screens (it dips in busy scenes at 2× resolution; 1.5× holds it
  better). 40 fps is there too, for less heat.
- **Full screen**, with the game drawing the extra width itself (not stretched), at up to **3× resolution**.
- **Touch controls**: both sticks, D-pad, A B X Y, L R ZL ZR, + and −. They hide while a controller is connected.
- **Controllers** (Xbox, PlayStation, Switch Pro, MFi) over Bluetooth, with **A/B following the labels** on the pad.
  The game's menus, map and saving show on the main screen (Pro Controller mode), so no second screen is needed.
- **Portrait and the iPhone Duo's fold**: open flat it's landscape; partly folded, the game sits above the fold and the
  controls below it. A setting picks Automatic, Landscape or Portrait.
- **Game Mode**, saves and settings in the **Files app**, the game's own **home screen icon** (made from your copy on
  your Mac), and pausing cleanly when you leave the app.
- Everything ZeldaWWHDRecomp offers on other platforms: its settings overlay, built-in mods and cheats, save states.
  Not its online mod list or its story system (letters, quests, the Story Notebook): they download mods that are built
  on the device, which iOS doesn't allow.

## What you need

- **A Mac with Apple silicon** and **Xcode** (free, from the App Store). The build has to happen on a Mac: iOS doesn't
  allow apps to compile code, so the game's code is translated and compiled before the app is made.
- **Your own copy** of The Wind Waker HD, **USA or Europe, version 0** (the disc or eShop release, without the update),
  as a Cemu archive (`.wua`), a disc image (`.wud`/`.wux` with its keys) or an extracted folder. The script checks it.
- **An iPhone on iOS 17 or later** with an A12 chip or newer. A recent iPhone is recommended.
- **An Apple account to sign it with.** A paid developer account is the tested way. The app asks for two capabilities,
  *extended virtual addressing* (the game's 4 GB of memory) and the *increased memory limit*; whether a free Apple ID
  with a sideloading tool (Sideloadly, AltStore, SideStore) gets them hasn't been tested. See [Known issues](#known-issues).

## Quick start

```bash
brew install cmake ninja
./make_ipa.sh "The Legend of Zelda - The Wind Waker HD (USA).wua"
```

That builds `dist/WindWakerHD.ipa`. The first run takes 30-60 minutes; later runs are much faster. Then:

1. Sideload the `.ipa` (Sideloadly, AltStore, SideStore), or sign and install it with Xcode (see BUILDING.md).
2. Copy the extracted game onto the phone: Finder → your iPhone → **Files** → **Wind Waker HD**, as a folder named
   `game`.
3. Open Wind Waker HD.

### Building offline

Every library the build needs (MoltenVK, SDL3, glslang, zlib, LZ4, zstd and a few for other platforms) is listed with its
exact version and SHA-256 in [tools/deps/deps.tsv](tools/deps/deps.tsv). `tools/deps/make_deps_archive.sh` bundles
them into one `wwhd-deps.tar`. With that file in the project folder (or `./make_ipa.sh ... --deps wwhd-deps.tar`), the
build takes every library from it and downloads nothing. Without it, the build downloads the same files from their
official sites and checks the same hashes. When a release of this repository has a `wwhd-deps.tar`, you can use that.

**[BUILDING.md](BUILDING.md)** walks through every step: installing, copying files, settings, saves and
troubleshooting. Coders who want to change the port: see **[docs/DEVELOPING.md](docs/DEVELOPING.md)**.

## Known issues

- **Played on one real phone so far**: an iPhone Duo (A20 Pro) on iOS 27.1. Other iPhones haven't been tried.
- **The game's memory is placed at a fixed address** (480 GB into the app's address space) that was measured on that
  phone. If another iPhone or a later iOS lays out memory differently, the app shows a black screen at start and its
  log (`captures/wwhd.log`) says `cannot reserve guest address space`.
- **Sideloading the `.ipa` hasn't been tested**, with a free Apple ID or a paid one. The app needs *extended virtual
  addressing* to reserve its memory; whether a sideloading tool passes it on, and whether a free Apple ID can have it,
  is unknown. If it's missing, the app shows a black screen and closes. Signing in Xcode with a paid developer account
  (BUILDING.md) is the tested way. If sideloading works for you, an issue saying so would help others.
- **120 fps at 2× resolution** dips in busy scenes (the GPU is at its limit). 1.5× or dynamic resolution helps.
- **The phone gets warm** at 2× and 60/120 fps. 1.5× and 40 or 60 fps run much cooler.
- **Code mods**, the online mod list, the story system and the world editor's tool interface aren't available on iOS
  (iOS apps can't build or load code, and the app downloads nothing).
- Launching from Xcode's **Run** button with the debugger can stop on the renderer's deliberate memory faults; the
  project's `ios/lldbinit` handles that, or start the app from the home screen.

## How it works, briefly

1. **Translate.** ZeldaWWHDRecomp's recompiler (`tools/recomp`) turns the game's PowerPC code (`code/cking.rpx` from
   your copy) into C. The Wii U system libraries the game uses are reimplemented natively.
2. **Draw.** The game's GX2 graphics commands go to ZeldaWWHDRecomp's Vulkan renderer, which runs on Metal through
   MoltenVK. SDL3 provides the window, controllers and sound.
3. **Build.** Everything is compiled with Xcode into one app for your iPhone.

## What Claude added

On top of ZeldaWWHDRecomp (v0.5.0):

- the iOS build: CMake for iOS, MoltenVK linked into the app, the memory layout iOS allows, entitlements, app icon
- the app shell: one window, the Files-app folder, pausing in the background, Game Mode, iOS defaults (60 fps, 2×,
  full screen, Pro Controller mode, A/B by label)
- 120 Hz on ProMotion: the Info.plist key, the refresh-rate request and triple buffering
- touch controls and a settings button (`runtime/src/platform/touch_controls.cpp`)
- portrait and the iPhone Duo's fold (`runtime/src/platform/screen_layout_ios.mm`)
- `make_ipa.sh`: from your copy of the game to an `.ipa` in one command

## Credits

- [ZeldaWWHDRecomp](https://github.com/ZeldaWWHDRecomp/ZeldaWWHDRecomp) and its contributors: the recompiler, runtime,
  renderers, settings overlay, mods and everything else the game runs on (MPL-2.0). Its README is kept in
  [docs/ZeldaWWHDRecomp-README.md](docs/ZeldaWWHDRecomp-README.md) with its full credits, including
  [ElFDA](https://github.com/ElFDA) (the European game), [rhemfur](https://github.com/rhemfur) (the Android port,
  whose on-screen control layout the iPhone's follows) and [GreenNaugahyde](https://github.com/GreenNaugahyde).
- [Cemu](https://github.com/cemu-project/Cemu): the GPU address library and shader decompiler ZeldaWWHDRecomp vendors
  (MPL-2.0).
- [MoltenVK](https://github.com/KhronosGroup/MoltenVK), [SDL](https://github.com/libsdl-org/SDL),
  [glslang](https://github.com/KhronosGroup/glslang), [Dear ImGui](https://github.com/ocornut/imgui),
  [{fmt}](https://github.com/fmtlib/fmt), [zstd](https://github.com/facebook/zstd), [LZ4](https://github.com/lz4/lz4),
  [zlib](https://github.com/madler/zlib) and the other libraries listed in [NOTICE.md](NOTICE.md).

The Legend of Zelda: The Wind Waker HD is © Nintendo. The Legend of Zelda, The Wind Waker and Wii U are trademarks of
Nintendo. This is an unofficial project, not affiliated with or endorsed by Nintendo.

## License

The code is under the Mozilla Public License 2.0 ([LICENSE](LICENSE)), like ZeldaWWHDRecomp; the iOS additions are
under the same licence. Third-party code keeps its own licence. See [NOTICE.md](NOTICE.md).
