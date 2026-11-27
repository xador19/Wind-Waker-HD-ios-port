# ios/

The iPhone build's own files. Players: see [BUILDING.md](../BUILDING.md). Coders: see
[docs/DEVELOPING.md](../docs/DEVELOPING.md).

| File | What it is |
|---|---|
| `build.sh` | A signed development build for your Apple developer team, installed on a connected iPhone (`--team TEAMID --game DIR --install`). The unsigned `.ipa` comes from `../make_ipa.sh`. |
| `iOS.cmake` | MoltenVK as the build's Vulkan (`Vulkan::Vulkan`), linked statically. |
| `Info.plist.in` | The app's Info.plist (orientations, Files-app sharing, controllers, ProMotion, Game Mode, the icon). |
| `wwhd.entitlements` | Extended virtual addressing and the increased memory limit (the tested way: a paid developer account). |
| `fetch_deps.sh` | Downloads MoltenVK for iOS into `deps/` and checks it. |
| `make_icon.sh` | Makes the home screen icon from the player's game into `local-res/` (never committed). |
| `lldbinit` | Lets Xcode's debugger pass the renderer's deliberate memory faults to the app. |
