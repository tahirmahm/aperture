import ApertureCore
import Testing

@Test func pointerTimersAreInterruptible() {
    var state = NotchState()
    state.send(.pointer(true))
    let entry = state.generation
    state.send(.pointer(false))
    state.send(.hoverElapsed(entry))
    #expect(state.mode == .dormant)
    state.send(.pointer(true))
    state.send(.hoverElapsed(state.generation))
    #expect(state.mode == .preview)
    state.send(.pointer(false))
    let exit = state.generation
    state.send(.click)
    state.send(.collapseElapsed(exit))
    #expect(state.mode == .compact)
    state.send(.click)
    #expect(state.mode == .expanded)
    state.send(.pointer(false))
    state.send(.collapseElapsed(state.generation))
    #expect(state.mode == .dormant)
}

@Test func acceptedAndCancelledDragsRespectCurrentPresentation() {
    var state = NotchState()
    state.send(.pin)
    state.send(.dragEntered)
    state.send(.dragEntered)
    #expect(state.mode == .dropTarget)
    state.send(.dragExited)
    #expect(state.mode == .pinned)
    state.send(.dragEntered)
    state.send(.dropAccepted)
    #expect(state.mode == .expanded)
    state.send(.dragExited)
    #expect(state.mode == .expanded)
}

@Test func activityBaselineSurvivesInteractionAndVisibilityChanges() {
    var state = NotchState()
    state.send(.activityCount(1))
    #expect(state.mode == .ambient)
    state.send(.activityCount(2))
    #expect(state.mode == .multipleActivities)
    state.send(.command)
    #expect(state.mode == .command)
    state.send(.notify)
    #expect(state.mode == .command)
    state.send(.dismiss)
    #expect(state.mode == .multipleActivities)
    state.send(.notify)
    #expect(state.mode == .notification)
    state.send(.notificationElapsed)
    #expect(state.mode == .multipleActivities)
    state.send(.visibility(false))
    state.send(.dragEntered)
    state.send(.activityCount(0))
    #expect(state.mode == .hidden)
    state.send(.visibility(true))
    #expect(state.mode == .dormant)
}

@Test func pinningSurvivesPointerExitAndCanBeReversed() {
    var state = NotchState()
    state.send(.expand)
    state.send(.pin)
    state.send(.pointer(false))
    state.send(.collapseElapsed(state.generation))
    #expect(state.mode == .pinned)
    state.send(.pin)
    #expect(state.mode == .expanded)
    state.send(.dismiss)
    #expect(state.mode == .dormant)
}
