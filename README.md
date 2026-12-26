# HeadMotion for macOS

[繁體中文](README.zh-TW.md) · [Download HeadMotion](https://github.com/Hank0101Chen/headmotion-macos/releases/latest) · [GitHub Actions](https://github.com/Hank0101Chen/headmotion-macos/actions/workflows/build.yml)

Use a compatible Sony headset to turn the camera in games that accept macOS mouse movement. **Mouse Look** converts yaw and pitch into relative horizontal and vertical motion. ETS2 uses the same controls as other games. HeadMotion does not install plugins, edit game files or require OpenTrack for this mode.

## Play

1. Download **[headmotion-macos.zip](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip)** from Releases. Unzip it and move **HeadMotion.app** into Applications. Builds are ad-hoc signed and not notarized.
2. Quit any previous tracker or companion. Connect the headset. Select **Mouse Look** and click **Allow Accessibility…** to allow mouse events in System Settings. Click **Start** and grant **Input Monitoring** for headset input if prompted. Restart the app after granting permissions if necessary.
3. Check that the live angles respond. Enter the game, enable its normal mouse camera and face forward. Press **Control–Option–M** to start camera movement. The first fresh sample sets neutral. Press the same shortcut to pause before opening in-game menus.
4. Use **Control–Option–R** to set a new neutral pose. To reset the in-game view itself, pause, center the camera using the game's controls, then resume facing forward.

Switching away from the target app pauses output. Stale input, sensor resets and permission loss also pause it. Press Control–Option–M again in the game to resume. Closing the HeadMotion window keeps tracking available from the headphone menu. Stop tracking before switching outputs.

## Tune the controls

| Style | Behavior |
| --- | --- |
| Follow | Sends changes in angle. Hold still to stop. Turning back applies the reverse movement. Start here for ETS2. |
| Continuous | Turning away from neutral controls rotation speed. Return to neutral to stop. |
| Hybrid | Follows small movements and adds sustained rotation past 15° on either axis. |

Start with horizontal 16, vertical 12 and a 2° dead zone. Adjust sensitivity in HeadMotion or the game, and use Invert X or Y to correct directions. Reset restores the defaults. These settings persist across launches. Camera motion always starts paused.

## Compatibility and upgrades

- Requires macOS 14+ on Apple Silicon or Intel and a headset exposing Android Head Tracker HID. AirPods input is not included.
- Mouse Look works with games that accept synthetic macOS mouse events. Raw input, filtering and some game policies may prevent control. Follow cannot guarantee exact return to center if the game applies acceleration or clamps the camera. Mouse movement also changes aim in games without independent free look. Roll is displayed only.
- **ETS2** — use the cabin view with normal mouse camera controls. No new plugin or profile setup is required. Quit all other UDP senders. Mouse Look opens no UDP socket, so an existing 0.2.0 plugin can stay installed and will time out. To remove it, quit ETS2 and use the previous app's Game setup or the legacy uninstall script. Removal resets the four bindings to defaults, preserving the backup.
- **OpenTrack UDP** remains an alternative for existing receivers. It disables mouse output and sends pose on loopback port 4242 and JSON on 4243. It also works with an existing ETS2 plugin.

## Build and test

Use Xcode with Swift 6, plus CMake 3.25+ for packaging. The Xcode project is checked in. Regenerate with XcodeGen from `macos/` when the source list or `project.yml` changes.

```sh
./script/build_and_run.sh --verify
./script/test_mouse_look.sh
./script/package.sh
```

Packaging runs tracker and camera tests, checks the app signature and both architectures, and writes a single-app ZIP and SHA256SUMS.txt in `dist/`. Tests create Quartz events without moving the system mouse. Verify input on actual hardware and in each target game before relying on compatibility.

The old ETS2 bridge is available to maintain existing installations via the optional CMake flag `-DBUILD_LEGACY_ETS2=ON`. It is excluded from the default build and the app. Its Intel integration tests require loopback UDP and Rosetta on Apple Silicon.

Derived from [Sony Head Tracker v2.2.0](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d) under the [MIT license](LICENSE). [SCS SDK license](third_party/scs-sdk-1.14/LICENSE.txt) applies to the legacy plugin. Unofficial project, unaffiliated with Sony or SCS Software.
