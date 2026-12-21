# Sony Head Tracker ETS2 for macOS

[繁體中文](README.zh-TW.md) · [Builds](https://github.com/Hank0101Chen/sony-head-tracker-ets2-macos/actions/workflows/build.yml)

**One app reads your headphones, controls tracking and handles global recentering.** The game loads a small input plugin automatically. The installer and the plugin are inside `SonyHeadTrackerETS2.app`. No separate Sony Head Tracker, ETS2 Companion, OpenTrack or Terminal is needed to play.

## First run

1. Use the **0.2.0** app from a unified build. On GitHub Actions, open a successful main build and download the macOS artifact. Extract the archive and its inner ZIP, then move the app to Applications. The older v0.1.0 release contains only the add-on.
2. Quit the original tracker, ETS2 Companion and ETS2. Launch **Sony Head Tracker ETS2**. Builds are ad-hoc signed and not notarized.
3. For a new installation, open **Game setup…**. Check the detected Steam game and profile, then click **Install / Update** once. With multiple profiles, choose the intended `controls_osx.sii` under `~/Library/Application Support/Euro Truck Simulator 2/{steam_profiles,profiles}/`. Use **Choose…** for a custom game location. If the existing v0.1.0 plugin and profile work, skip installation.
4. Connect your headphones and click **Start**. Grant Input Monitoring to the new app if prompted, restart it and start tracking again. Wait for live angles, then launch ETS2 using the selected profile.
5. Look straight ahead and press **Control–Option–R**. Change the shortcut or turn it off in the main window or headphone menu. Closing the window keeps tracking active. Use the menu to reopen, stop or quit.

The global shortcut, menu and Recenter button all reset the tracker's reference. The app and game now use the same center. The previous companion's shortcut preference is imported on first use. Tracking settings are stored separately from the original app.

## Compatibility and recovery

- macOS 14+, Apple Silicon or Intel. A compatible headset must expose the Android Head Tracker HID collection. AirPods and generic mouse emulation are outside this build.
- The bundled plugin targets the Intel macOS ETS2 executable. Apple Silicon runs the game through Rosetta. No Windows or native arm64 ETS2 plugin is included.
- Keep loopback UDP 4242 free for ETS2. The app sends six little-endian doubles (x, y, z, yaw, pitch, roll) with angles in degrees, plus JSON on 4243. The plugin retains the legacy 4244 receiver for compatibility. Do not run a second sender or the old companion. Tracking deactivates after 500 ms without a fresh sample.
- Setup writes the plugin and SCS license to the game's `Contents/MacOS/plugins` and changes four TrackIR expressions. If macOS denies access, review App Management and removable volume permissions. Reinstall after a game update if the plugin is missing.
- **Game setup… → Remove plugin…** removes the shared plugin and resets the selected profile's four bindings to standard TrackIR defaults. The initial `controls_osx.sii.sony-head-tracker.backup` is never overwritten. Recover any custom expressions from that backup. Quit the game before changing profiles.

## Development

Full Xcode with Swift 6 is required. The checked-in project builds the app and embeds the plugin. Regenerate with XcodeGen in `macos/` only after changing `project.yml` or the source file list.

```sh
./script/build_and_run.sh --verify
./script/package.sh
```

Packaging also requires CMake 3.25+, loopback UDP and Rosetta on Apple Silicon. It builds and tests the tracker, serializer, SCS callbacks, profile handling and bundled installer before writing a single-app ZIP and SHA256SUMS.txt to `dist/`. Tests use temporary profiles. Check live headset motion, the global shortcut while ETS2 is focused and in-game camera behavior on hardware.

## Credits

The macOS tracker is derived from [NicholasSlattery/sony-head-tracker v2.2.0](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d) under the [MIT license](LICENSE). The [SCS SDK license](third_party/scs-sdk-1.14/LICENSE.txt) ships with the plugin. Unofficial project, unaffiliated with Sony or SCS Software.
