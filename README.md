# Aperture

A native macOS menu bar app with a notch shelf. The current milestone implements a passive AppKit panel, SwiftUI shelf, Finder file and folder drops, a native file picker, Finder reveal, shelf pinning, and notch preferences.

## Build the development DMG

On macOS 14 or later, with full Xcode and Swift 6 selected, run:

```sh
Scripts/diagnose.sh
swift test
Scripts/package-local.sh
```

Pass `arm64` or `x86_64` to build for one architecture. The DMG and its SHA-256 checksum are written to `release/`. The development DMG is intended for local testing. Developer ID signing, notarization, and clean-Mac installation validation are required for a public release.

For a packaged debug build, run `Scripts/build-app.sh` and open the printed app path. Use Aperture’s menu bar item to open the shelf, change settings, pause, or quit. Shelf entries are temporary references. Removing an entry leaves the corresponding file in its original location.

See [the implementation tracker](Documentation/Implementation.md) for verification and remaining work.
