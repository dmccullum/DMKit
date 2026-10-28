import AppKit
import SwiftUI

extension View {
    /// Liquid Glass for a control that floats over content, never interactive and
    /// with no shadow or stroke on top. Under Reduce Transparency it becomes an
    /// opaque window-colored fill with a hairline.
    ///
    /// Use it only over content (a canvas, a video, an image). Panels, inspector
    /// cards and empty-state buttons stay flat.
    public func floatingGlass<S: InsettableShape>(in shape: S, tint: Color? = nil) -> some View {
        modifier(FloatingGlass(shape: shape, tint: tint))
    }
}

private struct FloatingGlass<S: InsettableShape>: ViewModifier {
    let shape: S
    let tint: Color?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(Color(nsColor: .windowBackgroundColor), in: shape)
                .dmHairline(shape)
        } else {
            content.glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: shape)
        }
    }
}
