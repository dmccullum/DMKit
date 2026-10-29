import AppKit
import Foundation
import SwiftUI
import Testing
@testable import DMKit

@Suite("Status message")
struct StatusMessageTests {
    @Test func shortMessagesStayTheMinimum() {
        #expect(StatusMessage("Copied Frame").displayDuration == StatusMessage.minimumDuration)
    }

    @Test func longMessagesStayLonger() {
        let words = Array(repeating: "word", count: 18).joined(separator: " ")
        #expect(StatusMessage(words).displayDuration == 6)
    }

    @Test func onlyPlainMessagesLeaveOnTheirOwn() {
        #expect(StatusMessage("Copied Frame").dismissesAutomatically)
        #expect(!StatusMessage("Exported", action: .init("Show in Finder") {}).dismissesAutomatically)
        #expect(!StatusMessage.progress("Rendering full-size image").dismissesAutomatically)
    }

    @Test func leadingImagesDontChangeTiming() {
        let thumbnail = NSImage(size: NSSize(width: 16, height: 9))
        let saved = StatusMessage("Saved Frame", leading: .thumbnail(thumbnail))
        #expect(saved.dismissesAutomatically)
        #expect(saved.displayDuration == StatusMessage.minimumDuration)
        #expect(!StatusMessage("Saved Frame", leading: .thumbnail(thumbnail), action: .init("Show in Finder") {})
            .dismissesAutomatically)
    }

    @Test func actionsCarryTheirTooltip() {
        #expect(StatusMessage.Action("Show in Finder", help: "⇧⌘R") {}.help == "⇧⌘R")
        #expect(StatusMessage.Action("Undo") {}.help == nil)
    }

    @Test func eachStatusIsNew() {
        #expect(StatusMessage("Copied") != StatusMessage("Copied"))
    }

    @Test func countdownPausesOnHover() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        var countdown = StatusCountdown(duration: 4, startingAt: start)
        #expect(countdown.timeLeft(at: start.addingTimeInterval(1)) == 3)

        countdown.pause(at: start.addingTimeInterval(1))
        #expect(countdown.isPaused)
        #expect(countdown.timeLeft(at: start.addingTimeInterval(30)) == nil)

        countdown.resume(at: start.addingTimeInterval(30))
        #expect(countdown.timeLeft(at: start.addingTimeInterval(31)) == 2)
    }

    @Test func countdownGivesTimeBackAfterHover() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        var countdown = StatusCountdown(duration: 4, startingAt: start)
        countdown.pause(at: start.addingTimeInterval(3.9))
        countdown.resume(at: start.addingTimeInterval(10))
        #expect(countdown.timeLeft(at: start.addingTimeInterval(10)) == StatusCountdown.minimumAfterHover)
    }
}

@Suite("Tokens")
struct TokenTests {
    @Test func innerRadiusIsOuterMinusPadding() {
        #expect(DMRadius.inner(outer: DMRadius.large, padding: 14) == DMRadius.small)
        #expect(DMRadius.inner(outer: DMRadius.medium, padding: 14) == 0)
        #expect(DMRadius.inner(outer: DMRadius.medium, padding: 14, minimum: 4) == 4)
        #expect(DMRadius.outer(inner: DMRadius.large, gap: 6) == 26)
    }

    @Test func glassFallbackHairlineRisesUnderIncreasedContrast() {
        for fallback in [FloatingGlassFallback.windowBackground, .darkStage] {
            #expect(fallback.hairline(.standard) == fallback.hairline)
            #expect(fallback.hairline(.increased) == fallback.increasedContrastHairline)
        }
        #expect(FloatingGlassFallback.darkStage != .windowBackground)
        #expect(EnvironmentValues().floatingGlassFallback == .windowBackground)
    }

    @Test func hairlineRisesUnderIncreasedContrast() {
        #expect(DMStroke.hairlineOpacity(.increased) > DMStroke.hairlineOpacity(.standard))
        #expect(DMStroke.hairlineWidth(.increased) > DMStroke.hairlineWidth(.standard))
    }
}
