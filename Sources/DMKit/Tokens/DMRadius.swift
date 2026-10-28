import CoreGraphics

/// Corner radii, in points. Nested shapes are concentric: a shape inset by
/// `padding` inside another uses `outer − padding`, so the gap between the two
/// edges is even all the way round the corner. A tile of 20 with 14 padding
/// holds 6-point thumbnails; a 6-point gap outside the tile gives a 26-point ring.
///
/// Floating bars and status capsules are capsules, and anything that follows the
/// window's own corners uses `ConcentricRectangle`, so neither needs a number here.
nonisolated public enum DMRadius {
    /// Thumbnails, swatches, fields and other small shapes inside a card or tile.
    public static let small: CGFloat = 6
    /// Inspector cards and grouped content.
    public static let medium: CGFloat = 12
    /// Tiles and drop zones that sit directly on the window's content.
    public static let large: CGFloat = 20

    /// The radius for a shape inset by `padding` inside one of radius `outer`,
    /// never less than `minimum`.
    public static func inner(outer: CGFloat, padding: CGFloat, minimum: CGFloat = 0) -> CGFloat {
        max(minimum, outer - padding)
    }

    /// The radius for a ring drawn `gap` points outside a shape of radius `inner`.
    public static func outer(inner: CGFloat, gap: CGFloat) -> CGFloat {
        max(0, inner + gap)
    }
}
