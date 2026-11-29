import AppKit
import SwiftUI

@main
struct ApertureApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let coordinator = AppCoordinator()
        app.setActivationPolicy(.accessory)
        app.delegate = coordinator
        withExtendedLifetime(coordinator) {
            app.run()
        }
    }
}

@MainActor
final class Shelf: ObservableObject {
    @Published private(set) var files: [URL] = []

    @discardableResult
    func add(_ urls: [URL]) -> Bool {
        let fileURLs = urls.filter(\.isFileURL).map(\.standardizedFileURL)
        var known = Set(files)
        files.append(contentsOf: fileURLs.filter { known.insert($0).inserted })
        return !fileURLs.isEmpty
    }

    func remove(_ url: URL) {
        files.removeAll { $0 == url }
    }

    func chooseFiles() {
        let picker = NSOpenPanel()
        picker.canChooseFiles = true
        picker.canChooseDirectories = true
        picker.allowsMultipleSelection = true
        NSApp.activate(ignoringOtherApps: true)
        picker.begin { [weak self] response in
            if response == .OK { self?.add(picker.urls) }
        }
    }
}

@MainActor
final class Preferences: ObservableObject {
    @Published var paused = UserDefaults.standard.bool(forKey: "paused") {
        didSet { UserDefaults.standard.set(paused, forKey: "paused"); changed?() }
    }
    @Published var allDisplays = UserDefaults.standard.bool(forKey: "allDisplays") {
        didSet { UserDefaults.standard.set(allDisplays, forKey: "allDisplays"); changed?() }
    }
    @Published var hoverDelay = UserDefaults.standard.object(forKey: "hoverDelay") as? Double ?? 0.2 {
        didSet { UserDefaults.standard.set(hoverDelay, forKey: "hoverDelay") }
    }
    @Published var collapseOnExit = UserDefaults.standard.object(forKey: "collapseOnExit") as? Bool ?? true {
        didSet { UserDefaults.standard.set(collapseOnExit, forKey: "collapseOnExit") }
    }
    var changed: (() -> Void)?
}

@MainActor
final class AppCoordinator: NSObject, NSApplicationDelegate {
    private let shelf = Shelf()
    private let preferences = Preferences()
    private var panels: [CGDirectDisplayID: NotchController] = [:]
    private var statusItem: NSStatusItem?
    private var settings: NSWindow?
    private var asleep = false
    private var sessionInactive = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        preferences.changed = { [weak self] in self?.reconcile() }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "viewfinder", accessibilityDescription: "Aperture")
        let menu = NSMenu()
        add("Open Shelf", #selector(openShelf), to: menu)
        add("Settings…", #selector(openSettings), key: ",", to: menu)
        add("Pause Aperture", #selector(togglePause), to: menu)
        menu.addItem(.separator())
        add("Quit Aperture", #selector(quit), key: "q", to: menu)
        item.menu = menu
        statusItem = item

        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(sleep), name: NSWorkspace.willSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(resignSession),
                              name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(activateSession),
                              name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        workspace.addObserver(self, selector: #selector(screenChanged),
                              name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        reconcile()
    }

    private func add(_ title: String, _ action: Selector, key: String = "", to menu: NSMenu) {
        let row = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        row.target = self
    }

    @objc private func screenChanged(_ notification: Notification) { reconcile() }
    @objc private func sleep(_ notification: Notification) { asleep = true; reconcile() }
    @objc private func wake(_ notification: Notification) { asleep = false; reconcile() }
    @objc private func resignSession(_ notification: Notification) { sessionInactive = true; reconcile() }
    @objc private func activateSession(_ notification: Notification) { sessionInactive = false; reconcile() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func togglePause() { preferences.paused.toggle() }

    @objc private func openShelf() {
        preferences.paused = false
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(pointer) }
        let preferred = screen?.apertureDisplayID.flatMap { panels[$0] }
        (preferred ?? panels.values.first)?.send(.expand)
    }

    @objc private func openSettings() {
        if settings == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(preferences: preferences)))
            window.title = "Aperture Settings"
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 430, height: 255))
            window.isReleasedWhenClosed = false
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    private func reconcile() {
        statusItem?.menu?.item(at: 2)?.title = preferences.paused ? "Resume Aperture" : "Pause Aperture"
        let screens = NSScreen.screens
        let primary = screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? screens.first
        let selected: [NSScreen]
        if preferences.paused || asleep || sessionInactive {
            selected = []
        } else {
            selected = preferences.allDisplays ? screens : primary.map { [$0] } ?? []
        }
        let selectedIDs = Set(selected.compactMap(\.apertureDisplayID))
        for id in Array(panels.keys) where !selectedIDs.contains(id) {
            panels.removeValue(forKey: id)?.hide()
        }
        for screen in selected {
            guard let id = screen.apertureDisplayID else { continue }
            if let panel = panels[id] {
                panel.screen = screen
                panel.layout()
            } else {
                panels[id] = NotchController(screen: screen, shelf: shelf, preferences: preferences)
            }
        }
    }
}

extension NSScreen {
    var apertureDisplayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}
