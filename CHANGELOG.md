# Changelog

## 0.3.0 — HeadMotion

- Use relative mouse movement in ETS2 and other mouse-look games without installing plugins.
- Switch between Follow, Continuous and Hybrid with saved sensitivity, inversion and dead zone.
- Press Control–Option–M in the game to enable or pause. Lose focus or tracking to pause automatically.
- Keep OpenTrack UDP as an exclusive alternative and the old plugin as an optional source build.
- Package one universal HeadMotion.app. No game files are changed.

## 0.2.0

- One universal macOS app with native Sony HID tracking and menu-bar controls.
- Global recenter and the window button now reset the same tracker filter.
- Bundled Intel ETS2 plugin with in-app setup, Steam library detection and removal.
- Existing v0.1.0 installations can keep their plugin and profile.
- Packaging verifies both architectures, signing and a temporary installation.

## 0.1.0

Initial standalone macOS add-on for the original Sony Head Tracker app.

- ETS2 absolute head-tracking input plugin receiving the original UDP format.
- Universal menu-bar companion with configurable global recenter shortcuts.
- Quaternion-based in-game recentering without modifying the original tracker.
- Prebuilt package with install/uninstall scripts, backups, and checksums.
- English primary README and Traditional Chinese documentation.
- Automated pose, loopback UDP/SCS, and profile round-trip tests.

Physical-headset, actual global-keypress, and in-game validation of this
standalone release is still pending.
