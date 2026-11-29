# Native foundation

SwiftPM builds the AppKit and SwiftUI executable and a platform-independent interaction library. The AppKit coordinator owns one panel per enabled display, reconciles it by display ID, and responds to workspace lifecycle notifications. Panel sizing follows the interaction reducer. Delayed pointer events carry a generation so an obsolete hover cannot override a newer click, drag, or lifecycle change.

The first shelf holds local file URL references for the current process. It accepts files and folders without opening them during import. SwiftUI exposes the references with Finder reveal, selection of files through an open panel, and removal from the shelf. Preferences use UserDefaults.

The app runs as a menu bar agent. The menu bar also provides access to a separate key-capable settings window. The build script assembles an application bundle from the SwiftPM executable and generates icon assets using AppKit. The release script ad hoc signs the app, verifies the signature, and packages a read-only development DMG.
