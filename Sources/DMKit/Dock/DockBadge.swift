import AppKit

/// A Dock badge for work that finished while the app was in the background. It
/// shows only while the app is inactive and clears when the app becomes active,
/// so it never sits on the icon of the app you're using.
///
/// ```swift
/// DockBadge.shared.showWhileInactive(count: finishedCards)
/// ```
public final class DockBadge {
    public static let shared = DockBadge()

    private var observer: NSObjectProtocol?

    private init() {}

    /// Shows `label` until the app becomes active. Does nothing while the app is active.
    public func showWhileInactive(_ label: String) {
        guard !NSApp.isActive, !label.isEmpty else { return }
        NSApp.dockTile.badgeLabel = label
        observeActivation()
    }

    /// Shows `count` until the app becomes active; zero clears the badge.
    public func showWhileInactive(count: Int) {
        if count > 0 {
            showWhileInactive(String(count))
        } else {
            clear()
        }
    }

    public func clear() {
        NSApp.dockTile.badgeLabel = nil
        if let observer {
            NotificationCenter.default.removeObserver(observer)
            self.observer = nil
        }
    }

    private func observeActivation() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { DockBadge.shared.clear() }
        }
    }
}
