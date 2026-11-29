public struct NotchState: Equatable, Sendable {
    public enum Mode: Equatable, Sendable {
        case dormant, ambient, preview, compact, expanded, dropTarget
        case command, multipleActivities, notification, pinned, hidden
    }

    public enum Event: Sendable {
        case pointer(Bool)
        case hoverElapsed(Int)
        case collapseElapsed(Int)
        case click, expand, dismiss, pin, command
        case dragEntered, dragExited, dropAccepted
        case activityCount(Int)
        case notify, notificationElapsed
        case visibility(Bool)
    }

    public private(set) var mode: Mode = .dormant
    public private(set) var generation = 0
    private var baseline: Mode = .dormant
    private var pointerInside = false
    private var beforeDrop: Mode?

    public init() {}

    public mutating func send(_ event: Event) {
        switch event {
        case .activityCount(let count):
            let previous = baseline
            baseline = count > 1 ? .multipleActivities : count == 1 ? .ambient : .dormant
            if mode == previous { mode = baseline }
        case .visibility(let visible):
            generation += 1
            pointerInside = false
            beforeDrop = nil
            mode = visible ? baseline : .hidden
        default:
            guard mode != .hidden else { return }
            interact(event)
        }
    }

    private mutating func interact(_ event: Event) {
        switch event {
        case .pointer(let inside):
            generation += 1
            pointerInside = inside
        case .hoverElapsed(let token):
            if token == generation, pointerInside, mode == baseline { mode = .preview }
        case .collapseElapsed(let token):
            if token == generation, !pointerInside, [.preview, .compact, .expanded].contains(mode) {
                mode = baseline
            }
        case .click:
            generation += 1
            switch mode {
            case .compact: mode = .expanded
            case .expanded, .pinned, .command: mode = baseline
            case .dropTarget: break
            default: mode = .compact
            }
        case .expand:
            generation += 1
            mode = .expanded
        case .dismiss:
            generation += 1
            beforeDrop = nil
            mode = baseline
        case .pin:
            generation += 1
            mode = mode == .pinned ? .expanded : .pinned
        case .command:
            generation += 1
            mode = .command
        case .dragEntered:
            guard mode != .dropTarget else { return }
            generation += 1
            beforeDrop = mode
            mode = .dropTarget
        case .dragExited:
            guard mode == .dropTarget else { return }
            mode = beforeDrop == .preview && !pointerInside ? baseline : (beforeDrop ?? baseline)
            beforeDrop = nil
        case .dropAccepted:
            guard mode == .dropTarget else { return }
            beforeDrop = nil
            mode = .expanded
        case .notify:
            if mode == baseline || mode == .preview { mode = .notification }
        case .notificationElapsed:
            if mode == .notification { mode = baseline }
        case .visibility, .activityCount:
            break
        }
    }
}
