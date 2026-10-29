import AppKit
import SwiftUI

/// Reports the window a SwiftUI view is in, as it joins or leaves one.
///
/// By default the report comes on the next turn of the main run loop, outside
/// the view update that moved the view, so the closure can set SwiftUI state.
/// By then a new window is already on screen. With `timing: .immediate` the
/// report comes synchronously from `viewWillMove(toWindow:)`, as SwiftUI puts the
/// view in its window, which for a new window is before it first shows, so a
/// saved frame applies without a visible jump. That call happens inside a view
/// update: work on the `NSWindow` there, and don't set SwiftUI state.
///
/// ```swift
/// content.background(WindowReader { window = $0 })
///
/// library.background(WindowReader(timing: .immediate) { window in
///     window?.setFrameUsingName("RecipeLibrary")
///     window?.setFrameAutosaveName("RecipeLibrary")
/// })
/// ```
public struct WindowReader: NSViewRepresentable {
    /// When `WindowReader` calls its closure.
    public enum Timing: Sendable {
        /// On the next turn of the main run loop, after the view has moved. The closure may set state.
        case deferred
        /// Synchronously, from `viewWillMove(toWindow:)`, with the window the view is joining
        /// (nil when it leaves). For a new window, that's before the window first shows.
        case immediate
    }

    private let timing: Timing
    private let onChange: (NSWindow?) -> Void

    public init(timing: Timing = .deferred, _ onChange: @escaping (NSWindow?) -> Void) {
        self.timing = timing
        self.onChange = onChange
    }

    public func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.timing = timing
        view.onChange = onChange
        return view
    }

    public func updateNSView(_ view: ReaderView, context: Context) {
        view.timing = timing
        view.onChange = onChange
    }

    public final class ReaderView: NSView {
        var timing: Timing = .deferred
        var onChange: (NSWindow?) -> Void = { _ in }

        override public func hitTest(_ point: NSPoint) -> NSView? { nil }

        override public func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            guard timing == .immediate, newWindow !== window else { return }
            onChange(newWindow)
        }

        override public func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard timing == .deferred else { return }
            let window = window
            // Out of the view update that moved it, so the callback can set state.
            DispatchQueue.main.async { [onChange] in onChange(window) }
        }
    }
}

/// A weak reference, so the environment doesn't keep a closed window alive.
struct WeakWindow: Equatable {
    weak var window: NSWindow?

    static func == (lhs: WeakWindow, rhs: WeakWindow) -> Bool {
        lhs.window === rhs.window
    }
}

extension EnvironmentValues {
    @Entry var weakHostingWindow = WeakWindow()

    /// The window this view is in, once an ancestor applies `.providesHostingWindow()`.
    /// Pass it to `NSSavePanel.present(in:)`, alerts and other window-modal AppKit API.
    public var hostingWindow: NSWindow? {
        weakHostingWindow.window
    }
}

extension View {
    /// Puts this view's window in the environment as `\.hostingWindow` for
    /// everything inside it. Apply it once, at the root of each window's content.
    public func providesHostingWindow() -> some View {
        modifier(HostingWindowProvider())
    }
}

private struct HostingWindowProvider: ViewModifier {
    @State private var window = WeakWindow()

    func body(content: Content) -> some View {
        content
            .environment(\.weakHostingWindow, window)
            .background(WindowReader { newWindow in
                if newWindow !== window.window { window = WeakWindow(window: newWindow) }
            })
    }
}

#Preview("Window reader") {
    @Previewable @State var title = "Not in a window yet"
    Text(title)
        .padding()
        .background(WindowReader { window in
            title = window.map { "In “\($0.title)”, \(Int($0.frame.width)) points wide" } ?? "Not in a window"
        })
        .frame(width: 320, height: 120)
}
