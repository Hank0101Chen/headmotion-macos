# HeadMotion for macOS

[Download HeadMotion](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip) · [繁體中文](README.zh-TW.md) · [GitHub Actions](https://github.com/Hank0101Chen/headmotion-macos/actions/workflows/build.yml)

Turn your head to look around in games on your Mac. HeadMotion uses the motion sensors in compatible Sony headphones to move the camera horizontally and vertically through the game's mouse controls.

## What you need

- A Mac with Apple Silicon or Intel running macOS 14 or later.
- A headset that supports Android Head Tracker HID. AirPods are currently unsupported.
- A game that accepts simulated mouse movement. Games that read only raw hardware input may ignore it.

## Start playing

1. [Download the ZIP](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip), unzip it and move **HeadMotion.app** to Applications. The app is ad-hoc signed and has not been notarized by Apple.
2. Connect your headset and open HeadMotion. Select **Mouse Look** and click **Allow Accessibility…** to let HeadMotion move the mouse.
3. Click **Start**. If prompted, grant **Input Monitoring** to read headset motion. Restart the app if required, then check that the angles change when you turn your head.
4. Enter the game and check that moving your mouse turns the camera. Face forward and press **Control–Option–M**. Press it again to pause before opening an in-game menu.

| Shortcut | Action |
| --- | --- |
| **Control–Option–M** | Start or pause camera control in the active game. Each start sets your current head position as neutral. |
| **Control–Option–R** | Recalibrate your neutral head position. You can change this shortcut in HeadMotion. |

Camera control pauses when you switch apps or lose tracking. Press **Control–Option–M** in the game to resume. Closing the window keeps HeadMotion available in the menu bar.

## Choose a camera mode

| Mode | What happens when you turn your head |
| --- | --- |
| **Follow** | The camera moves with your head and stops when you hold still. Try this in the cabin view of Euro Truck Simulator 2. |
| **Continuous** | The farther you turn, the faster the camera rotates. Face forward to stop. |
| **Hybrid** | Small movements work like Follow. Beyond 15° on either axis, the camera keeps turning. |

Start with the default horizontal sensitivity of 16, vertical sensitivity of 12 and a 2° dead zone. Increase the dead zone if small movements shift the view. Use **Invert X** or **Invert Y** if an axis feels reversed. **Reset** restores the defaults.

## Camera tips

- To realign the view, pause tracking, center the camera with the game's controls, then resume facing forward. Mouse acceleration and camera limits can affect how closely the view follows your return to center.
- In games without independent free look, turning your head also moves your aim. HeadMotion displays roll but only uses yaw and pitch for mouse movement.
- To send pose data to another app, stop tracking and select **OpenTrack UDP**. This mode disables mouse movement and sends pose data on localhost port 4242 and JSON on 4243.

## Build and test

Use Xcode with Swift 6 and CMake 3.25+ for packaging. The Xcode project is checked in. Regenerate it with XcodeGen from `macos/` when the source list or `project.yml` changes.

```sh
./script/build_and_run.sh --verify
./script/test_mouse_look.sh
./script/package.sh
```

Packaging runs tracker and camera tests, checks the app signature and both architectures, and writes the ZIP and SHA256SUMS.txt to `dist/`. Tests create Quartz events without moving the system mouse. Individual games and headsets still need hardware testing.

## Credits

Derived from [Sony Head Tracker](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d) under the [MIT license](LICENSE). See also the [SCS SDK license](third_party/scs-sdk-1.14/LICENSE.txt). HeadMotion is an independent project unaffiliated with Sony or SCS Software.
