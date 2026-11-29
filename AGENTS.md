# Aperture engineering

Use SwiftUI for content and AppKit for windowing, display geometry and drag ingress. Keep the interaction reducer platform-independent and make window behavior consume its state. Use public Apple APIs and keep passive panels out of the keyboard focus chain.

Keep user data local by default. Treat external files and pasteboards as untrusted. Preserve originals, never execute files implicitly, and keep file paths and clipboard content out of diagnostics. Add capabilities only when the underlying implementation supports them.

Run the portable tests for reducer changes and build and exercise the app on macOS for native changes. Record actual verification in the implementation tracker. Keep distribution local unless the owner explicitly authorizes publishing. Keep credentials and generated releases out of Git.
