import AppKit

/// Progress on the Dock icon, so long work stays visible while the window is
/// behind other apps. Redraws at most twice a second and only when the bar would
/// visibly move, but never leaves a stale value: a skipped update is drawn when
/// the interval ends, and completion draws at once.
///
/// ```swift
/// DockProgress.shared.show(exported / total)
/// DockProgress.shared.hide()
/// ```
public final class DockProgress {
    public static let shared = DockProgress()

    private var view: DockProgressView?
    private var throttle = DockProgressThrottle()
    private var pending: Task<Void, Never>?
    private var latest = 0.0

    private init() {}

    /// Shows `fraction`, from 0 to 1, on the Dock icon; nil shows the plain icon.
    public func show(_ fraction: Double?) {
        guard let fraction else {
            hide()
            return
        }
        latest = fraction
        switch throttle.decision(for: fraction, at: .now) {
        case .draw:
            draw(fraction)
        case .skip:
            break
        case .defer(let delay):
            guard pending == nil else { return }
            pending = Task { [weak self] in
                try? await Task.sleep(for: .seconds(delay))
                guard let self, !Task.isCancelled else { return }
                self.pending = nil
                if self.throttle.decision(for: self.latest, at: .now) == .draw {
                    self.draw(self.latest)
                }
            }
        }
    }

    /// Shows the plain icon.
    public func hide() {
        pending?.cancel()
        pending = nil
        throttle = DockProgressThrottle()
        guard view != nil else { return }
        view = nil
        NSApp.dockTile.contentView = nil
        NSApp.dockTile.display()
    }

    private func draw(_ fraction: Double) {
        pending?.cancel()
        pending = nil
        let tile = NSApp.dockTile
        let view = self.view ?? DockProgressView()
        view.frame = NSRect(origin: .zero, size: tile.size)
        view.fraction = fraction
        if tile.contentView !== view {
            tile.contentView = view
            self.view = view
        }
        throttle.didDraw(fraction, at: .now)
        tile.display()
    }
}

/// When to redraw the Dock tile. Every redraw is a trip to the Dock, and the bar
/// is under a hundred points wide, so it draws in hundredths, at most once per
/// `interval`, except that the first value and completion always draw at once.
nonisolated public struct DockProgressThrottle: Equatable, Sendable {
    public enum Decision: Equatable, Sendable {
        case draw
        /// Nothing visible would change.
        case skip
        /// Too soon; draw the latest value after this many seconds.
        case `defer`(TimeInterval)
    }

    public var interval: TimeInterval
    public private(set) var drawnHundredths: Int?
    public private(set) var drawnAt: Date?

    public init(interval: TimeInterval = 0.5) {
        self.interval = interval
    }

    public static func hundredths(_ fraction: Double) -> Int {
        Int((min(1, max(0, fraction)) * 100).rounded())
    }

    public func decision(for fraction: Double, at now: Date) -> Decision {
        let hundredths = Self.hundredths(fraction)
        guard let drawnHundredths, let drawnAt else { return .draw }
        if hundredths == drawnHundredths { return .skip }
        if hundredths == 100 { return .draw }
        let elapsed = now.timeIntervalSince(drawnAt)
        return elapsed >= interval ? .draw : .defer(interval - elapsed)
    }

    public mutating func didDraw(_ fraction: Double, at now: Date) {
        drawnHundredths = Self.hundredths(fraction)
        drawnAt = now
    }
}

/// The app icon with an accent-colored progress bar along its foot.
private final class DockProgressView: NSView {
    var fraction = 0.0

    override func draw(_ dirtyRect: NSRect) {
        NSApp.applicationIconImage?.draw(in: bounds)
        var bar = NSRect(x: bounds.width * 0.12, y: bounds.height * 0.08,
                         width: bounds.width * 0.76, height: max(6, bounds.height * 0.07))
        NSColor.black.withAlphaComponent(0.45).setFill()
        NSBezierPath(roundedRect: bar, xRadius: bar.height / 2, yRadius: bar.height / 2).fill()
        bar = bar.insetBy(dx: 1.5, dy: 1.5)
        bar.size.width = max(bar.height, bar.width * min(1, max(0, fraction)))
        NSColor.controlAccentColor.setFill()
        NSBezierPath(roundedRect: bar, xRadius: bar.height / 2, yRadius: bar.height / 2).fill()
    }
}
