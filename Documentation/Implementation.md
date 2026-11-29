# Implementation tracker

| Milestone | Status |
| --- | --- |
| 1. Native foundation | Source and local packaging scripts implemented. macOS build, launch, and installer verification pending. |
| 2. Universal shelf | Pending Milestone 1 DMG. |
| 3. File processing | Pending. |
| 4. System and productivity integrations | Pending. |
| 5. Developer infrastructure | Pending. |
| 6. Workflow intelligence | Pending. |
| 7. Production hardening | Pending. |

## Milestone 1 scope

The shelf supports standard file URLs, including folders, held in memory. File promises, persistent collections, drag-out, thumbnails and Quick Look are deferred to the universal shelf milestone. The state model represents activity, notification and command presentations. Their producers and full UI are future milestones. SwiftUI content and corner transitions use a spring unless Reduce Motion is active. The AppKit window bounds snap to the current presentation to limit pointer capture.

The DMG script includes original installer artwork as an image on the volume. Custom Finder background and icon placement are pending. Production signing and notarization are pending.

## Native acceptance checklist

- [ ] Build the arm64 and universal app using the selected Xcode SDK.
- [ ] Launch an app installed from the mounted DMG.
- [ ] Check the notch anchor and pointer travel on a physical MacBook notch.
- [ ] Verify drag ingress for files and folders, cancel a drag, and verify Finder reveal and picker import.
- [ ] Check hover delay, collapse, pinning, repeated interaction and Reduce Motion.
- [ ] Verify menu bar shortcuts, settings, pause and relaunch persistence.
- [ ] Check display changes, spaces, fullscreen, menu bar auto-hide, lock, sleep and wake.
- [ ] Verify focus and menu bar event routing.
- [ ] Record actual evidence and resolve defects before advancing to Milestone 2.

## Verification recorded on 2026-11-29

The workspace host ran x86_64 Linux. Swift 6.2.4 in the official Swift Docker image built the core and passed all four Swift Testing tests. The Swift frontend parsed the native UI and artwork generator sources. Shell syntax checks and the Info.plist structure check passed. The packaging entry point reported its macOS requirement. Xcode, the macOS SDK, signing tools and disk image tools were unavailable on this host. AppKit type checking, native execution, hardware behavior and a generated DMG remain unverified.
