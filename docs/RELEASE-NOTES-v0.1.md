# Wind Waker HD for iPhone v0.1: first release

The Legend of Zelda: The Wind Waker HD (Wii U), **statically recompiled into a native iPhone app** on top of
[ZeldaWWHDRecomp](https://github.com/ZeldaWWHDRecomp/ZeldaWWHDRecomp) v0.5.0, running at **60 or 120 fps**, full screen,
with touch controls, controller support and a portrait layout for the iPhone Duo's fold.

> **Unofficial**, not affiliated with Nintendo. No game files, keys or built `.ipa` are shared here or in issues.
>
> **A hobby project, released as is.** It was built and tested on a single iPhone (an iPhone Duo), with no guaranteed
> support. Claude built it with xador19, and it's out because a lot of work went into it and people should know a port
> like this is possible.

### No game here: you build it from your own copy

There's no app to download. The game's code ends up inside the app, so each player builds their own from their own
copy (USA or Europe, version 0) on a Mac:

```bash
brew install cmake ninja
./make_ipa.sh "The Legend of Zelda - The Wind Waker HD (USA).wua"
```

Every library is pinned and checked by SHA-256. With `wwhd-deps.tar` (if attached to this release) in the project
folder, the build downloads nothing at all.

The full guide is **[BUILDING.md](../BUILDING.md)**. Signing it in Xcode with a paid
Apple developer account is the tested way to install it; sideloading the `.ipa` (free or paid Apple ID) hasn't been tested.

### What's in it

- **Native**: the game's code compiled for the iPhone, no emulator and no JIT
- **60 / 120 fps** by frame interpolation (the game logic keeps its 30 steps a second), with ProMotion support
- **Full screen** with the game drawing the extra width, up to 3× resolution
- **Touch controls** and **controllers** (A/B by the labels on the pad), menus and saving on the main screen
- **Portrait and the iPhone Duo's fold**: the game above the fold, the controls below
- **Game Mode**, saves in the Files app, the game's own home screen icon (made from your copy)

### Known issues

- Played on one real phone so far (iPhone Duo, iOS 27.1); the game's memory address was measured on it.
- Sideloading the `.ipa` (Sideloadly, AltStore, SideStore; free or paid Apple ID) hasn't been tested. The app needs
  *extended virtual addressing*; without it, it shows a black screen and closes.
- 120 fps at 2× resolution dips in busy scenes; the phone gets warm at 2× (1.5× and 40/60 fps help).
- No code mods, online mod list or story system on iOS: the app downloads nothing while it runs.

### Thanks

[ZeldaWWHDRecomp](https://github.com/ZeldaWWHDRecomp/ZeldaWWHDRecomp) and its contributors for the recompiler and
everything the game runs on, [Cemu](https://github.com/cemu-project/Cemu) for the GPU pieces it vendors, and
[MoltenVK](https://github.com/KhronosGroup/MoltenVK), [SDL](https://github.com/libsdl-org/SDL) and the other libraries in
[NOTICE.md](../NOTICE.md).
