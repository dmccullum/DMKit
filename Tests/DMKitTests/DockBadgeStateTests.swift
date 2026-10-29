import Testing
@testable import DMKit

@Suite("Dock badge")
struct DockBadgeStateTests {
    @Test func shownBadgesSurviveActivation() {
        var state = DockBadgeState()
        state.show("3/10")
        state.appDidBecomeActive()
        #expect(state.label == "3/10")
        #expect(!state.clearsOnActivation)
    }

    @Test func inactiveBadgesClearOnActivation() {
        var state = DockBadgeState()
        state.showWhileInactive("✓", appIsActive: false)
        #expect(state.label == "✓")
        state.appDidBecomeActive()
        #expect(state.label == nil)
    }

    @Test func inactiveBadgesWaitForTheBackground() {
        var state = DockBadgeState()
        state.showWhileInactive(count: 4, appIsActive: true)
        #expect(state.label == nil)

        state.show("3/10")
        state.showWhileInactive("✓", appIsActive: true)
        #expect(state.label == "3/10")
    }

    @Test func showReplacesAnInactiveBadgeAndStaysPut() {
        var state = DockBadgeState()
        state.showWhileInactive("2", appIsActive: false)
        state.show("5/10")
        state.appDidBecomeActive()
        #expect(state.label == "5/10")
    }

    @Test func zeroAndEmptyClear() {
        var state = DockBadgeState()
        state.show(count: 3)
        #expect(state.label == "3")
        state.show(count: 0)
        #expect(state.label == nil)

        state.showWhileInactive(count: 2, appIsActive: false)
        state.showWhileInactive(count: 0, appIsActive: false)
        #expect(state.label == nil)
        #expect(!state.clearsOnActivation)

        state.show("1/2")
        state.show("")
        #expect(state.label == nil)
    }
}
