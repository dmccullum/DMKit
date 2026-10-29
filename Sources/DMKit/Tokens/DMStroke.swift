import SwiftUI

/// Hairlines and card fills, as opacities of `Color.primary`. Increase Contrast
/// raises the hairline so edges stay visible.
nonisolated public enum DMStroke {
    /// A card's fill.
    public static let fillOpacity: Double = 0.045
    /// A hairline at standard contrast.
    public static let hairlineOpacity: Double = 0.07
    /// A hairline under Increase Contrast.
    public static let increasedHairlineOpacity: Double = 0.35

    public static func hairlineOpacity(_ contrast: ColorSchemeContrast) -> Double {
        contrast == .increased ? increasedHairlineOpacity : hairlineOpacity
    }

    public static func hairlineWidth(_ contrast: ColorSchemeContrast) -> CGFloat {
        contrast == .increased ? 1.5 : 1
    }
}

extension View {
    /// Strokes the inside edge of `shape` with the family hairline, raised under
    /// Increase Contrast. Not for glass: glass carries its own edge.
    public func dmHairline<S: InsettableShape>(_ shape: S) -> some View {
        modifier(HairlineModifier(shape: shape))
    }
}

private struct HairlineModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content.overlay {
            shape.strokeBorder(Color.primary.opacity(DMStroke.hairlineOpacity(contrast)),
                               lineWidth: DMStroke.hairlineWidth(contrast))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
