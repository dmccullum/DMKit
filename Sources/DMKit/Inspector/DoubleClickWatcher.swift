import AppKit
import SwiftUI

/// Watches for double-clicks landing on the view it sits behind. An `NSSlider`
/// keeps its clicks to itself, so a SwiftUI gesture never sees them; this reads
/// them from one app-wide event monitor shared by every watcher, instead of one
/// monitor per slider.
final class DoubleClickWatcher: NSView {
    var perform: () -> Void = {}

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            Self.watchers.remove(self)
        } else {
            Self.watchers.add(self)
        }
        Self.updateMonitor()
    }

    private static let watchers = NSHashTable<DoubleClickWatcher>.weakObjects()
    private static var monitor: Any?

    private static func updateMonitor() {
        if watchers.count == 0, let installed = monitor {
            NSEvent.removeMonitor(installed)
            monitor = nil
        } else if watchers.count > 0, monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                MainActor.assumeIsolated { handle(event) }
                return event
            }
        }
    }

    private static func handle(_ event: NSEvent) {
        guard event.clickCount == 2, let window = event.window else { return }
        for watcher in watchers.allObjects where watcher.window === window {
            let point = watcher.convert(event.locationInWindow, from: nil)
            if watcher.bounds.contains(point) {
                // After the slider has taken the click, so the reset wins.
                let perform = watcher.perform
                DispatchQueue.main.async { perform() }
            }
        }
    }

    struct Representable: NSViewRepresentable {
        let perform: () -> Void

        func makeNSView(context: Context) -> DoubleClickWatcher {
            let view = DoubleClickWatcher()
            view.perform = perform
            return view
        }

        func updateNSView(_ view: DoubleClickWatcher, context: Context) {
            view.perform = perform
        }
    }
}
