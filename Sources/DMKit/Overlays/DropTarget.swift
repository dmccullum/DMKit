import SwiftUI

/// The family drop outline: a dashed accent line (2.5 points, dashes of 9 with
/// gaps of 6) over a faint accent fill, inset from the edge and concentric with
/// the shape it sits in. It shows only while something it accepts is over it.
///
/// Empty states that take a drop follow one copy pattern:
/// - the app's own mark;
/// - “Drop <things> to <verb>”, such as “Drop images to squish”;
/// - one `.borderedProminent` button whose title is the File menu item word for
///   word, such as “Open Video…”.
public struct DropTargetOutline: ViewModifier {
    private let isTargeted: Bool
    private let inset: CGFloat
    private let cornerRadius: CGFloat?
    private let filled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - inset: Distance from the view's edge to the outline.
    ///   - cornerRadius: The radius of the shape the outline sits in; the
    ///     outline uses that minus `inset`. Nil follows the container shape
    ///     (the window's corners, or a card's `.containerShape`).
    ///   - filled: Whether the faint accent fill shows inside the line. Pass
    ///     false over content that should stay untinted, such as a photo.
    public init(isTargeted: Bool, inset: CGFloat = 12, cornerRadius: CGFloat? = nil, filled: Bool = true) {
        self.isTargeted = isTargeted
        self.inset = inset
        self.cornerRadius = cornerRadius
        self.filled = filled
    }

    public func body(content: Content) -> some View {
        content
            .overlay {
                if isTargeted {
                    outline
                        .padding(inset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            .animation(DMMotion.snappy.animation(reduceMotion: reduceMotion), value: isTargeted)
            .sensoryFeedback(.alignment, trigger: isTargeted) { _, new in new }
    }

    @ViewBuilder private var outline: some View {
        if let cornerRadius {
            outline(in: RoundedRectangle(cornerRadius: DMRadius.inner(outer: cornerRadius, padding: inset), style: .continuous))
        } else {
            outline(in: ConcentricRectangle())
        }
    }

    private func outline<S: Shape>(in shape: S) -> some View {
        ZStack {
            if filled {
                shape.fill(Color.accentColor.opacity(0.06))
            }
            // Centered on the edge rather than inside it, which a concentric shape can't do.
            shape.stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2.5, dash: [9, 6]))
        }
    }
}

extension View {
    /// Draws the family drop outline while `isTargeted`, for views that manage
    /// their own `dropDestination`.
    public func dropTargetOutline(
        _ isTargeted: Bool,
        inset: CGFloat = 12,
        cornerRadius: CGFloat? = nil,
        filled: Bool = true
    ) -> some View {
        modifier(DropTargetOutline(isTargeted: isTargeted, inset: inset, cornerRadius: cornerRadius, filled: filled))
    }

    /// Accepts dropped items of `type` and draws the family drop outline while
    /// they're over this view.
    public func dropTarget<T: Transferable>(
        for type: T.Type,
        inset: CGFloat = 12,
        cornerRadius: CGFloat? = nil,
        filled: Bool = true,
        action: @escaping ([T], CGPoint) -> Bool
    ) -> some View {
        modifier(DropTarget(type: type, inset: inset, cornerRadius: cornerRadius, filled: filled,
                            isTargetedBinding: nil, action: action))
    }

    /// Accepts dropped items of `type`, draws the family drop outline while
    /// they're over this view, and sets `isTargeted` to match, so the view can
    /// react to the hover itself (lift an icon, change its copy).
    ///
    /// ```swift
    /// @State private var isTargeted = false
    ///
    /// emptyState
    ///     .scaleEffect(isTargeted ? 1.04 : 1)
    ///     .dropTarget(for: URL.self, isTargeted: $isTargeted) { urls, _ in model.open(urls) }
    /// ```
    public func dropTarget<T: Transferable>(
        for type: T.Type,
        inset: CGFloat = 12,
        cornerRadius: CGFloat? = nil,
        filled: Bool = true,
        isTargeted: Binding<Bool>,
        action: @escaping ([T], CGPoint) -> Bool
    ) -> some View {
        modifier(DropTarget(type: type, inset: inset, cornerRadius: cornerRadius, filled: filled,
                            isTargetedBinding: isTargeted, action: action))
    }
}

private struct DropTarget<T: Transferable>: ViewModifier {
    let type: T.Type
    let inset: CGFloat
    let cornerRadius: CGFloat?
    let filled: Bool
    let isTargetedBinding: Binding<Bool>?
    let action: ([T], CGPoint) -> Bool
    @State private var isTargeted = false

    func body(content: Content) -> some View {
        content
            .dropDestination(for: type) { items, location in
                action(items, location)
            } isTargeted: { targeted in
                isTargeted = targeted
                if let isTargetedBinding, isTargetedBinding.wrappedValue != targeted {
                    isTargetedBinding.wrappedValue = targeted
                }
            }
            .dropTargetOutline(isTargeted, inset: inset, cornerRadius: cornerRadius, filled: filled)
    }
}

#Preview("Drop target") {
    VStack(spacing: 10) {
        Image(systemName: "film")
            .font(.largeTitle)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        Text("Drop a video to pluck a frame")
            .font(.title3)
            .fontWeight(.semibold)
        Button("Open Video…") {}
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
    }
    .frame(width: 480, height: 320)
    .dropTargetOutline(true, cornerRadius: DMRadius.large)
}

#Preview("Outline only, reporting hover") {
    @Previewable @State var isTargeted = false
    LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
        .overlay {
            Text(isTargeted ? "Release to open" : "Drop an image here")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
        }
        .frame(width: 480, height: 320)
        .dropTarget(for: URL.self, cornerRadius: DMRadius.large, filled: false, isTargeted: $isTargeted) { _, _ in true }
}
