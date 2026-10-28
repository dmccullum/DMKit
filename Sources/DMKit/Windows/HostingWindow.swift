import AppKit
import SwiftUI

/// Reports the window a SwiftUI view is in, as it joins or leaves one.
///
/// ```swift
/// content.background(WindowReader { window = $0 })
/// ```
public struct WindowReader: NSViewRepresentable {
    private let onChange: (NSWindow?) -> Void

    public init(_ onChange: @escaping (NSWindow?) -> Void) {
        self.onChange = onChange
    }

    public func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = onChange
        return view
    }

    public func updateNSView(_ view: ReaderView, context: Context) {
        view.onChange = onChange
    }

    public final class ReaderView: NSView {
        var onChange: (NSWindow?) -> Void = { _ in }

        override public func hitTest(_ point: NSPoint) -> NSView? { nil }

        override public func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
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
