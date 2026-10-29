import AppKit

/// The Dock icon's badge.
///
/// - `show(_:)` badges the icon until you change or clear it, such as a running
///   “3/10” while the app is in front.
/// - `showWhileInactive(_:)` is for work that finished while the app was in the
///   background. It badges only while the app is inactive and clears when the app
///   becomes active, so it never sits on the icon of the app you're using.
///
/// ```swift
/// DockBadge.shared.show("\(done)/\(total)")
/// DockBadge.shared.showWhileInactive(count: finishedCards)
/// ```
public final class DockBadge {
    public static let shared = DockBadge()

    private var state = DockBadgeState()
    private var observer: NSObjectProtocol?

    private init() {}

    /// The label on the icon now, or nil.
    public var label: String? { state.label }

    /// Shows `label` whether or not the app is active, until the next change or
    /// `clear()`. An empty label clears the badge.
    public func show(_ label: String) {
        state.show(label)
        apply()
    }

    /// Shows `count` whether or not the app is active; zero clears the badge.
    public func show(count: Int) {
        state.show(count: count)
        apply()
    }

    /// Shows `label` until the app becomes active. Does nothing while the app is active.
    public func showWhileInactive(_ label: String) {
        state.showWhileInactive(label, appIsActive: NSApp.isActive)
        apply()
    }

    /// Shows `count` until the app becomes active; zero clears the badge.
    public func showWhileInactive(count: Int) {
        state.showWhileInactive(count: count, appIsActive: NSApp.isActive)
        apply()
    }

    public func clear() {
        state.clear()
        apply()
    }

    private func apply() {
        if NSApp.dockTile.badgeLabel != state.label {
            NSApp.dockTile.badgeLabel = state.label
        }
        if state.clearsOnActivation {
            observeActivation()
        } else if let observer {
            NotificationCenter.default.removeObserver(observer)
            self.observer = nil
        }
    }

    private func observeActivation() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                let badge = DockBadge.shared
                badge.state.appDidBecomeActive()
                badge.apply()
            }
        }
    }
}

/// What the Dock badge shows and whether activating the app clears it.
nonisolated struct DockBadgeState: Equatable, Sendable {
    private(set) var label: String?
    /// True while the label is one that `showWhileInactive` put up.
    private(set) var clearsOnActivation = false

    mutating func show(_ label: String) {
        guard !label.isEmpty else { return clear() }
        self.label = label
        clearsOnActivation = false
    }

    mutating func show(count: Int) {
        count > 0 ? show(String(count)) : clear()
    }

    /// Leaves the badge as it is while the app is active.
    mutating func showWhileInactive(_ label: String, appIsActive: Bool) {
        guard !appIsActive, !label.isEmpty else { return }
        self.label = label
        clearsOnActivation = true
    }

    mutating func showWhileInactive(count: Int, appIsActive: Bool) {
        count > 0 ? showWhileInactive(String(count), appIsActive: appIsActive) : clear()
    }

    mutating func appDidBecomeActive() {
        if clearsOnActivation { clear() }
    }

    mutating func clear() {
        label = nil
        clearsOnActivation = false
    }
}
