import AppKit
import SwiftUI

/// The family's three curves: snappy for hover and selection, smooth for panels
/// and scrolling, spring for anything joining, leaving or reflowing. Under
/// Reduce Motion each becomes a short fade with no travel or overshoot.
public enum DMMotion: Sendable, CaseIterable {
    /// `.snappy(duration: 0.18)`.
    case snappy
    /// `.smooth(duration: 0.3)`.
    case smooth
    /// `.spring(duration: 0.5, bounce: 0.15)`.
    case spring

    /// The curve as designed.
    public var animation: Animation {
        switch self {
        case .snappy: .snappy(duration: 0.18)
        case .smooth: .smooth(duration: 0.3)
        case .spring: .spring(duration: 0.5, bounce: 0.15)
        }
    }

    /// What stands in for the curve under Reduce Motion.
    public var reducedAnimation: Animation {
        .easeInOut(duration: self == .snappy ? 0.12 : 0.2)
    }

    public func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? reducedAnimation : animation
    }

    /// Reads the system setting, for code outside a view (window frames, AppKit).
    public static var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// `transition`, or a plain fade under Reduce Motion.
    public static func transition(_ transition: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : transition
    }
}

/// `withAnimation` using a family curve, faded under Reduce Motion.
public func withDMAnimation<Result>(_ motion: DMMotion, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(motion.animation(reduceMotion: DMMotion.reduceMotion), body)
}

extension View {
    /// `.animation(_:value:)` using a family curve, faded under Reduce Motion.
    public func dmAnimation<V: Equatable>(_ motion: DMMotion, value: V) -> some View {
        modifier(DMAnimationModifier(motion: motion, value: value))
    }
}

private struct DMAnimationModifier<V: Equatable>: ViewModifier {
    let motion: DMMotion
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(motion.animation(reduceMotion: reduceMotion), value: value)
    }
}
