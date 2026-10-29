import AppKit
import SwiftUI

/// What a floating glass control becomes under Reduce Transparency: an opaque
/// fill in its shape, with a hairline that rises under Increase Contrast.
nonisolated public struct FloatingGlassFallback: Equatable, Sendable {
    public var fill: Color
    /// The hairline at standard contrast.
    public var hairline: Color
    /// The hairline under Increase Contrast.
    public var increasedContrastHairline: Color

    public init(
        fill: Color,
        hairline: Color = Color.primary.opacity(DMStroke.hairlineOpacity),
        increasedContrastHairline: Color = Color.primary.opacity(DMStroke.increasedHairlineOpacity)
    ) {
        self.fill = fill
        self.hairline = hairline
        self.increasedContrastHairline = increasedContrastHairline
    }

    /// The window background color with the family hairline. The default.
    public static let windowBackground = FloatingGlassFallback(fill: Color(nsColor: .windowBackgroundColor))

    /// A near-black fill (11% white) with a white hairline (16%, 50% under
    /// Increase Contrast), for white controls over video or another dark stage,
    /// where a light window color would flash in the middle of the picture.
    public static let darkStage = FloatingGlassFallback(
        fill: Color(white: 0.11),
        hairline: .white.opacity(0.16),
        increasedContrastHairline: .white.opacity(0.5)
    )

    public func hairline(_ contrast: ColorSchemeContrast) -> Color {
        contrast == .increased ? increasedContrastHairline : hairline
    }
}

extension EnvironmentValues {
    /// The Reduce Transparency fallback for floating glass that doesn't name its own.
    @Entry public var floatingGlassFallback: FloatingGlassFallback = .windowBackground
}

extension View {
    /// Liquid Glass for a control that floats over content, never interactive and
    /// with no shadow or stroke on top. Under Reduce Transparency it becomes an
    /// opaque fill with a hairline: `fallback`, or when that's nil the one
    /// `.floatingGlassFallback(_:)` set around it, which is the window background
    /// color unless something sets it.
    ///
    /// Use it only over content (a canvas, a video, an image). Panels, inspector
    /// cards and empty-state buttons stay flat.
    public func floatingGlass<S: InsettableShape>(
        in shape: S,
        tint: Color? = nil,
        fallback: FloatingGlassFallback? = nil
    ) -> some View {
        modifier(FloatingGlass(shape: shape, tint: tint, fallback: fallback))
    }

    /// Sets the Reduce Transparency fallback for every floating glass control
    /// inside this view (`FloatingBar`, `StatusCapsule`, `.floatingGlass(in:)`),
    /// such as `.darkStage` around a video player's controls.
    public func floatingGlassFallback(_ fallback: FloatingGlassFallback) -> some View {
        environment(\.floatingGlassFallback, fallback)
    }
}

private struct FloatingGlass<S: InsettableShape>: ViewModifier {
    let shape: S
    let tint: Color?
    let fallback: FloatingGlassFallback?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.floatingGlassFallback) private var environmentFallback
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        if reduceTransparency {
            let fallback = fallback ?? environmentFallback
            content
                .background(fallback.fill, in: shape)
                .overlay {
                    shape.strokeBorder(fallback.hairline(contrast), lineWidth: DMStroke.hairlineWidth(contrast))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        } else {
            content.glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: shape)
        }
    }
}

#Preview("Glass and its fallbacks") {
    let controls = HStack(spacing: 16) {
        Image(systemName: "backward.frame.fill")
        Image(systemName: "play.fill")
        Image(systemName: "forward.frame.fill")
    }
    .font(.title3)
    .padding(.horizontal, 18)
    .padding(.vertical, 10)

    VStack(spacing: 16) {
        controls
            .foregroundStyle(.white)
            .floatingGlass(in: Capsule())
        controls
            .foregroundStyle(.white)
            .floatingGlass(in: Capsule(), fallback: .darkStage)
            .environment(\._accessibilityReduceTransparency, true)
        controls
            .floatingGlass(in: Capsule())
            .environment(\._accessibilityReduceTransparency, true)
    }
    .frame(width: 420, height: 300)
    .background(LinearGradient(colors: [.black, .indigo], startPoint: .top, endPoint: .bottom))
}
