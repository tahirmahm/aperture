import AppKit
import ApertureCore
import SwiftUI

@MainActor
private final class PassivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class NotchController: ObservableObject {
    @Published private(set) var mode: NotchState.Mode = .dormant
    @Published private(set) var capHeight: CGFloat = 28
    private var state = NotchState()
    private let preferences: Preferences
    private let panel: NSPanel
    private var pointerTask: Task<Void, Never>?
    var screen: NSScreen

    init(screen: NSScreen, shelf: Shelf, preferences: Preferences) {
        self.screen = screen
        self.preferences = preferences
        panel = PassivePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isExcludedFromWindowsMenu = true
        panel.isMovable = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]

        let root = InteractionView()
        root.onPointer = { [weak self] in self?.pointer($0) }
        root.onDrag = { [weak self] in self?.send($0) }
        root.onImport = { [weak shelf] in shelf?.add($0) ?? false }
        let hosted = FirstClickHostingView(rootView: NotchView(controller: self, shelf: shelf))
        hosted.autoresizingMask = [.width, .height]
        hosted.frame = root.bounds
        root.addSubview(hosted)
        panel.contentView = root
        layout()
        panel.orderFrontRegardless()
    }

    func hide() {
        pointerTask?.cancel()
        send(.visibility(false))
        // Break the hosting view's ownership of its observable controller.
        panel.orderOut(nil)
        panel.contentView = nil
    }

    func send(_ event: NotchState.Event) {
        state.send(event)
        guard mode != state.mode else { return }
        mode = state.mode
        if mode != .hidden { layout() }
    }

    private func pointer(_ inside: Bool) {
        send(.pointer(inside))
        pointerTask?.cancel()
        guard inside || preferences.collapseOnExit else { return }
        let generation = state.generation
        let delay = inside ? preferences.hoverDelay : 0.35
        pointerTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(delay))
            } catch { return }
            self?.send(inside ? .hoverElapsed(generation) : .collapseElapsed(generation))
        }
    }

    func layout() {
        let frame = screen.frame
        let physical = screen.safeAreaInsets.top > 0
        let top = physical ? frame.maxY : min(frame.maxY - 5, screen.visibleFrame.maxY - 5)
        let nextCap = physical ? max(24, screen.safeAreaInsets.top) : 30
        if capHeight != nextCap { capHeight = nextCap }

        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        let gap = left.flatMap { left in right.map { ($0.minX - left.maxX, ($0.minX + left.maxX) / 2) } }
        let center = physical ? gap?.1 ?? frame.midX : frame.midX
        let baseWidth = physical ? max(gap?.0 ?? 0, 150) : 142
        let size: NSSize
        switch mode {
        case .preview, .compact:
            size = NSSize(width: 290, height: capHeight + 58)
        case .dropTarget:
            size = NSSize(width: 340, height: capHeight + 108)
        case .expanded, .pinned, .command:
            size = NSSize(width: 386, height: capHeight + 248)
        default:
            size = NSSize(width: baseWidth, height: capHeight + (physical ? 9 : 0))
        }

        let width = min(size.width, frame.width)
        let x = min(max(center - width / 2, frame.minX), frame.maxX - width)
        // Keep the menu-bar wings outside the panel's interactive frame.
        let bodyTop = physical && size.height > capHeight + 9 ? top - capHeight : top
        let height = size.height - (top - bodyTop)
        panel.setFrame(NSRect(x: x, y: bodyTop - height, width: width, height: height), display: true)
    }
}

@MainActor
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
private final class InteractionView: NSView {
    var onPointer: ((Bool) -> Void)?
    var onDrag: ((NotchState.Event) -> Void)?
    var onImport: (([URL]) -> Bool)?
    private var tracking: NSTrackingArea?

    init() {
        super.init(frame: .zero)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self)
        tracking = area
        addTrackingArea(area)
    }

    override func mouseEntered(with event: NSEvent) { onPointer?(true) }
    override func mouseExited(with event: NSEvent) { onPointer?(false) }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard sender.draggingSourceOperationMask.contains(.copy), !files(from: sender).isEmpty else { return [] }
        onDrag?(.dragEntered)
        return .copy
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) {
        onDrag?(.dragExited)
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let accepted = onImport?(files(from: sender)) ?? false
        onDrag?(accepted ? .dropAccepted : .dragExited)
        return accepted
    }

    private func files(from sender: any NSDraggingInfo) -> [URL] {
        let objects = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
        ) as? [NSURL] ?? []
        return objects.map { $0 as URL }
    }
}
