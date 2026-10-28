import Foundation
import Testing
@testable import DMKit

@Suite("Dock progress throttle")
struct DockProgressThrottleTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test func firstValueDraws() {
        #expect(DockProgressThrottle().decision(for: 0.2, at: start) == .draw)
    }

    @Test func invisibleChangeSkips() {
        var throttle = DockProgressThrottle()
        throttle.didDraw(0.201, at: start)
        #expect(throttle.decision(for: 0.204, at: start.addingTimeInterval(2)) == .skip)
    }

    @Test func tooSoonDefersForTheRestOfTheInterval() {
        var throttle = DockProgressThrottle(interval: 0.5)
        throttle.didDraw(0.2, at: start)
        guard case .defer(let delay) = throttle.decision(for: 0.3, at: start.addingTimeInterval(0.2)) else {
            Issue.record("Expected a deferred draw")
            return
        }
        #expect(abs(delay - 0.3) < 1e-6)
    }

    @Test func afterTheIntervalDraws() {
        var throttle = DockProgressThrottle(interval: 0.5)
        throttle.didDraw(0.2, at: start)
        #expect(throttle.decision(for: 0.3, at: start.addingTimeInterval(0.5)) == .draw)
    }

    @Test func completionAlwaysDraws() {
        var throttle = DockProgressThrottle(interval: 0.5)
        throttle.didDraw(0.97, at: start)
        #expect(throttle.decision(for: 1, at: start.addingTimeInterval(0.01)) == .draw)
        throttle.didDraw(1, at: start.addingTimeInterval(0.01))
        #expect(throttle.decision(for: 1, at: start.addingTimeInterval(0.02)) == .skip)
    }

    @Test func clampsOutOfRangeFractions() {
        #expect(DockProgressThrottle.hundredths(-0.5) == 0)
        #expect(DockProgressThrottle.hundredths(1.7) == 100)
        #expect(DockProgressThrottle.hundredths(0.555) == 56)
    }
}
