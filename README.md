# Sony Head Tracker for ETS2 — macOS

**An unofficial add-on for [Sony Head Tracker](https://github.com/NicholasSlattery/sony-head-tracker), not a replacement tracker app.**

Use the original Sony Head Tracker macOS download to read your headset, then add this project's ETS2 input plugin and menu-bar companion to control the cabin camera and recenter it with a global keyboard shortcut. You do not need to modify or rebuild the original app.

[Download the add-on](https://github.com/Hank0101Chen/sony-head-tracker-ets2-macos/releases/latest) · [繁體中文](README.zh-TW.md)

## What is included

- **ETS2 input plugin:** sends absolute yaw, pitch, and roll into the game's head-tracking inputs from the original tracker's UDP output.
- **ETS2 Companion:** a menu-bar app with a configurable, persistent global recenter shortcut. The default is **Control–Option–R**.
- **Install and uninstall scripts:** configure four TrackIR expressions in your ETS2 profile, with a backup before the first change.

The add-on does not read your headset or emulate a mouse. Install the original Sony Head Tracker separately.

## Requirements

- macOS 14 or later.
- The [original Sony Head Tracker v2.2.0 macOS download](https://github.com/NicholasSlattery/sony-head-tracker/releases/tag/v2.2.0): `sony-head-tracker-v2.2.0-macos-universal.zip`, plus a headset supported by that project.
- The native macOS **x86_64** edition of Euro Truck Simulator 2. On Apple Silicon, the game and plugin run through Rosetta; the companion runs natively.
- Free local UDP ports **4242** and **4244**. Do not run OpenTrack or another receiver on these ports, and use only one tracker sender.

The prebuilt add-on needs neither Xcode nor CMake. Windows ETS2 and an arm64 game executable are not supported by this plugin build.

## Quick start

1. Download and set up the **original Sony Head Tracker** macOS app. Follow its Input Monitoring permission instructions.
2. Download `sony-head-tracker-ets2-macos.zip` from this repository's [Releases](https://github.com/Hank0101Chen/sony-head-tracker-ets2-macos/releases/latest). Download this asset, not GitHub's automatically generated source-code archive.
3. Extract the ZIP, quit ETS2, and run **`install.command`**. It looks for the default Steam installation and a single local profile.
4. Open the original tracker app, set its UDP output port to **4242**, and press **Start**.
5. Open **`ETS2Companion.app`** from the add-on package. An **ETS2** item appears in the menu bar.
6. Launch ETS2 with the configured profile, look straight ahead, and press **Control–Option–R** to center the cabin view.

For a custom installation or multiple profiles, run this from the extracted package in Terminal:

```sh
./install.command \
  --game-app "/path/to/Euro Truck Simulator 2.app" \
  --controls "/path/to/controls_osx.sii"
```

The app and plugin are **ad-hoc signed, not notarized**. If macOS blocks the downloaded app or installer, review the blocked item in **System Settings > Privacy & Security > Open Anyway**. The add-on does not install a daemon or configure automatic startup.

To verify the archive, put `SHA256SUMS.txt` alongside the ZIP and run:

```sh
shasum -a 256 -c SHA256SUMS.txt
```

## What the recenter shortcut changes

**Recenter changes the ETS2 camera's center. It does not reset the angles shown in the original tracker app.** The original v2.2.0 GUI has no external recenter interface, so this add-on applies its own three-dimensional rotation reference inside the plugin.

```text
Original Sony Head Tracker app ── UDP 4242 ──> ETS2 plugin ──> Cabin camera
                                                  ^
ETS2 Companion ── global shortcut / UDP 4244 ───────┘
```

Choose **Control–Option–R**, **Control–Shift–R**, **Command–Shift–R**, **Control–Option–C**, or **Off** from the companion's menu. Your choice is saved. If registration fails, choose another shortcut; avoid running a second companion or an older tracker fork using the same shortcut.

The menu's **Recenter sent** message means a UDP command was sent, not that the game acknowledged it. ETS2 must have loaded the plugin, be polling input, and be receiving a fresh pose. Resume tracking or gameplay and press the shortcut again if necessary.

The center survives a brief headset disconnect and resets when the game restarts. If you restart the original tracker or use its own Recenter button, press the companion's shortcut again to establish the new game center. The original CLI's SIGUSR1 interface is not used; this tool never sends that signal to the GUI app.

This is an **ETS2-specific add-on**, not a general external recenter interface for the original app, OpenTrack, or other games.

## Tracking behavior

- Accepts the original tracker's 48-byte OpenTrack UDP packet: six little-endian doubles in `(x, y, z, yaw, pitch, roll)` order, with angles in degrees. Translation is ignored.
- Uses absolute orientation with a 0.2-degree stabilization band. Holding a head angle holds the camera rather than continuously moving it.
- Uses quaternion-based recentering for combined rotations and angle wrapping.
- Disables head-tracking output after 500 ms without a valid pose. Recenter ignores missing or stale tracking data.
- Retains absolute clamping behavior; it does not implement anti-windup.

## Uninstall and backups

Quit ETS2 and run **`uninstall.command`** from the extracted package. It accepts the same `--game-app` and `--controls` arguments as the installer. Quit the companion from its menu, then remove its app bundle if no longer needed.

The installer copies the plugin and SCS SDK license to the game's `Contents/MacOS/plugins` directory and changes only four `trackir*` expressions in the selected profile. Before the first edit it creates `controls_osx.sii.sony-head-tracker.backup`; subsequent installs preserve that backup.

Uninstall restores the four **standard** TrackIR expressions. It does not automatically restore any previous custom expressions. Recover those manually from the retained backup if needed.

## Build from source

This repository is self-contained. Building requires CMake 3.25 or later and Xcode's macOS SDK:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./script/build_and_run.sh
./script/package.sh
```

The companion is built as an **arm64/x86_64 universal app**. The plugin and SCS integration-test executable are built as **x86_64**. Running the integration test on Apple Silicon requires Rosetta and local UDP socket access; stop other receivers using 4242 or 4244 first.

`script/package.sh` creates `dist/sony-head-tracker-ets2-macos.zip` and `dist/SHA256SUMS.txt`. GitHub Actions also builds and uploads these artifacts.

For a source checkout, install the plugin with `./script/install_ets2_plugin.sh`. The root `install.command` is intended for the prebuilt package.

Optionally configure with `-DSHT_TRACKER_SOURCE=/absolute/path/to/sony-head-tracker` to test the original repository's serializer directly. Normal builds do not require that checkout.

## Validation status

Automated tests cover packet conversion and rejection, stale data, recentering, angle wrapping, SCS callbacks with actual loopback UDP input and recenter commands, and profile installation/uninstallation with backup preservation. The original v2.2.0 source serializer has also passed compatibility testing.

The companion has been built and launched locally. **End-to-end physical-headset, keyboard-shortcut, and in-game validation of this standalone release is still pending.** Automated tests do not replace that validation.

## Attribution and license

Derived from [NicholasSlattery/sony-head-tracker](https://github.com/NicholasSlattery/sony-head-tracker) and the ETS2 integration developed in the macOS-only tracker fork. Original copyright notices are preserved in [LICENSE](LICENSE).

Tracker-derived code is MIT licensed. Bundled SCS SDK headers retain their own [license](third_party/scs-sdk-1.14/LICENSE.txt).

This unofficial add-on is not affiliated with or endorsed by Sony or SCS Software.
