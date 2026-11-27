# Building Wind Waker HD for your iPhone

This guide goes from your own copy of The Wind Waker HD to the game on your iPhone. You only need to type a couple of
commands. Everything else is clicking.

**Before you start:** this is an unofficial hobby port, not affiliated with Nintendo, with no guaranteed support. No game
files, keys or built `.ipa` are shared here or in issues. It's been played on one phone (an
iPhone Duo on iOS 27.1). The tested way to install it uses a **paid Apple developer account**; sideloading with a free
Apple ID hasn't been tried (step 4).

## 1. Get the Mac ready (once)

You need a Mac with Apple silicon (M1 or newer) and about **20 GB of free space**.

1. Install **Xcode** from the Mac App Store, open it once and let it install its components. Make sure the
   **iOS** platform is installed (Xcode → Settings → Components).
2. Install **Homebrew** from [brew.sh](https://brew.sh) if you don't have it.
3. Open **Terminal** and install the two tools the build needs:
   ```bash
   brew install cmake ninja
   ```
   Everything else (the libraries, MoltenVK) is downloaded and built by the script itself.
4. Download this project (the green **Code** button → **Download ZIP**, or `git clone`) and put it somewhere easy to
   find, for example `~/WindWakerHD-iOS`.

## 2. Get your game ready

You need **your own** copy of The Wind Waker HD, **USA or Europe, version 0**: the disc or eShop release, **without the
update**. Any of these works:

- a **Cemu archive** (`.wua`, made with Cemu's "Convert to compressed Wii U archive"). It may also hold the update and
  DLC; the script takes the game itself and leaves the rest.
- a **disc image** (`.wud` or `.wux`) with its **disc key** (a `.key` file with the same name, next to it) and the
  **Wii U common key** (a `common.key` file next to it, or pass `--common-key FILE`)
- an **extracted game folder**, the one that holds `code`, `content` and `meta`

The script checks the game's code file (`code/cking.rpx`) against the two versions the port is built for and stops
with a clear message if yours is something else.

## 3. Build the app

In Terminal, go to the project folder and run the script with your game:

```bash
cd ~/WindWakerHD-iOS
./make_ipa.sh ~/Downloads/"The Legend of Zelda - The Wind Waker HD (USA).wua"
```

The script takes 7 steps and prints each one. **The first run takes 30-60 minutes.** It builds the extractor, extracts
and checks your game, translates the game's code, downloads the libraries, then builds the app. Later runs reuse all
of that. When it's done you get:

```
Done: dist/WindWakerHD.ipa
```

It also tells you where it put the extracted game (`build/ios-release/game`), which you'll copy to the phone in step 5.

Other options: `--bundle-id`, `--cpu` (see below), `--deps` (below) and `--clean` (start over). `./make_ipa.sh --help`
lists them.

**`--deps`, building without downloads:** if you have `wwhd-deps.tar` (attached to a release of this repository, or
made with `tools/deps/make_deps_archive.sh`), put it in the project folder or pass `--deps wwhd-deps.tar`. The script
then takes every library from it and downloads nothing. Without it, the libraries come from their official sites. They
are checked against the same SHA-256 hashes either way.

> The `.ipa` contains code translated from your game. Keep it to yourself.

**`--cpu`:** the app is built for every iPhone that runs iOS 17 (A12 chip and newer). If you only care about your own
phone, building for its chip runs a little faster: `--cpu apple-a17` for an A17 phone, `apple-a18`, and so on. The app
then won't start on older phones.

## 4. Install it on your iPhone

**What the app needs:** the game expects 4 GB of memory at one fixed place, and iOS only gives an app that much address
space with the *extended virtual addressing* capability. The app also asks for the *increased memory limit*. Signing in
Xcode with a paid developer account gives it both, and that's the tested way. Whether sideloading with a free Apple ID
gets them hasn't been tested: try it, and if the app shows a black screen and closes, the capability is missing.

### With Xcode (tested)

This is how the port was tested. You need Xcode signed in with your paid developer account (Xcode → Settings →
Accounts) and your iPhone connected with a cable, unlocked, with **Developer Mode** on (Settings → Privacy & Security →
Developer Mode; the phone restarts).

1. Find your **Team ID**: [developer.apple.com/account](https://developer.apple.com/account) → Membership details.
2. In Terminal, in the project folder:
   ```bash
   ios/build.sh --team YOURTEAMID --game build/ios-release/game
   ```
   This makes a signed build in `build/ios` from the same game. **The first time**, open
   `build/ios/wwhd_recomp.xcodeproj` in Xcode, choose the **wwhd** scheme and your iPhone at the top, and press
   **Run** once: that creates your signing certificate and the app's profile with both capabilities. Then press Stop,
   run the command again with `--install` at the end, and it installs on the phone.
3. On the iPhone, if it says *Untrusted Developer*: Settings → General → VPN & Device Management → trust your profile.

The signature lasts a year. To renew it, run the same command again with the phone connected; your saves stay.

### With Sideloadly, AltStore or SideStore (not tested)

`dist/WindWakerHD.ipa` is unsigned, for sideloading tools, and it records the two capabilities it needs. Whether
Sideloadly, AltStore or SideStore pass them on when they sign it, with a free Apple ID or a paid account, **hasn't
been tested**. If you try it and
the app opens a black screen and closes, the capabilities didn't make it: use the Xcode way above. If it works, an issue
saying so would help others.

## 5. Put your game on the phone

The app reads the game from its own folder, which you can open from the Mac or from the Files app.

1. Open the app once (it closes or shows a black screen without the game; that's expected). This creates its folder.
2. Connect the iPhone, open **Finder**, select the iPhone and go to the **Files** tab.
3. Drag the extracted game folder onto **Wind Waker HD**, named **`game`** (the script's folder,
   `build/ios-release/game`, already has that name). If Finder asks, replace the empty `game` folder that's there. It's
   about 1.7 GB.

The folder ends up like this:

```
Wind Waker HD/
  game/          code/, content/, meta/ (your game)
  save/user/     cking.sav: your save (back it up from here)
  config/        settings, controls, save states, screenshots
  captures/      wwhd.log, the log (attach it to an issue)
  env.txt        optional advanced options, one WWHD_NAME=value per line
```

**Bringing a save:** a Wind Waker HD save from a Wii U (backed up with a save manager such as SaveMii) or from Cemu
(`mlc01/usr/save/00050000/10143500/user/80000001/`) works as it is. Close the game, back up the phone's `save/user`,
then copy `cking.sav` and the `cking_pic*.sav` files into `save/user`.

## 6. Play

- **Settings:** tap the **☰** button at the top left, or hold **Select / Minus** (Xbox: View) on a controller for half a
  second. With a controller: D-pad to move, A to choose, LB/RB for tabs, B to close. Everything is saved.
  - **Frame rate:** 30 / 40 / 60 / 120 (60 is the default; 120 needs a ProMotion screen)
  - **Resolution:** 1× / 1.5× / 2× (the default) / 3×, and dynamic resolution
  - **Aspect ratio:** *Window* (the default) fills the screen
  - **Screen:** Automatic (portrait while an iPhone Duo is partly folded), Landscape or Portrait
- **Touch controls:** shown while no controller is connected. The controller button next to ☰ shows or hides them.
- **Controllers:** connect them in iPhone Settings → Bluetooth. A and B follow the labels on the pad.
- **Saves:** the game saves to `save/user/cking.sav`. Copy it out now and then: deleting the app deletes it.

## Troubleshooting

- **The script stops with an error:** it names a log in `build/ios-release/logs/`. Look at the end of that file. Run
  the script again after fixing the problem; finished steps are skipped. `--clean` starts over.
- **"Xcode has no iOS SDK":** Xcode → Settings → Components → install iOS.
- **"is not version 0 of the USA or European game":** the port needs the release without the update (and not the
  Japanese one). With a `.wua`, the game inside must be that release too.
- **Black screen, then the app closes:** look at `captures/wwhd.log` in the app's folder. `cannot reserve guest address
  space` means the *extended virtual addressing* capability is missing (see step 4), or your phone lays out memory
  differently from the one this was tested on (open an issue with the log). `game/code/cking.rpx` not found means the
  game folder isn't in place (step 5).
- **120 fps feels like 60:** turn off Low Power Mode and *Limit Frame Rate* (Settings → Accessibility → Motion). At 2×
  the phone may simply be at its limit: try 1.5×.
- **The phone gets hot:** 1.5× resolution and 40 or 60 fps make a big difference.
- **It stops in Xcode's debugger with EXC_BAD_ACCESS:** that's the renderer's deliberate memory tracking. Press Stop and
  start the app from the home screen.
