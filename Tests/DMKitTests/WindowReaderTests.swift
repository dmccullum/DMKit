import AppKit
import Testing
@testable import DMKit

@Suite("Window reader")
struct WindowReaderTests {
    @Test func immediateTimingReportsBeforeTheWindowShows() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
                              styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let reader = WindowReader.ReaderView()
        reader.timing = .immediate
        var reported: [NSWindow?] = []
        reader.onChange = { reported.append($0) }

        window.contentView?.addSubview(reader)
        #expect(reported.count == 1)
        #expect(reported.first.flatMap { $0 } === window)
        #expect(!window.isVisible)

        reader.removeFromSuperview()
        #expect(reported.count == 2)
        #expect(reported.last.flatMap { $0 } == nil)
    }

    @Test func deferredTimingWaitsForTheRunLoop() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
                              styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let reader = WindowReader.ReaderView()
        var reported = 0
        reader.onChange = { _ in reported += 1 }

        window.contentView?.addSubview(reader)
        #expect(reported == 0)
    }
}
