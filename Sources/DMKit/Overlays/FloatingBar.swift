import SwiftUI

/// A glass bar for controls over content: a transport, a zoom bar, a color
/// tray. A capsule unless you pass a `shape`. Regular control size, the same
/// inner padding everywhere, and no shadow or stroke on the glass. The bar itself
/// never takes `.interactive()`, so a slider or scrubber inside it doesn't make
/// the whole bar flex.
///
/// Buttons inside the bar use `.buttonStyle(.floatingBar)`, which is not glass:
/// a glass button inside the glass bar would be glass on glass. Standalone glass
/// buttons beside the bar go in `accessory`, with `.buttonStyle(.glass)`, the one
/// place interactive glass belongs; the bar and its accessories share one
/// `GlassEffectContainer`, so they render and morph as siblings.
///
/// ```swift
/// FloatingBar {
///     Button("Zoom Out", systemImage: "minus.magnifyingglass", action: zoomOut).buttonStyle(.floatingBar)
///     Slider(value: $zoom, in: 0.25...4) { Text("Zoom") }.labelsHidden()
///     Button("Zoom In", systemImage: "plus.magnifyingglass", action: zoomIn).buttonStyle(.floatingBar)
/// } accessory: {
///     Button("Zoom to Fit", systemImage: "arrow.up.left.and.arrow.down.right", action: fit)
///         .labelStyle(.iconOnly)
///         .buttonStyle(.glass)
/// }
/// ```
///
/// Rows of controls, or a grid, stack vertically in a rounded rectangle; a
/// capsule's ends would cut into them:
///
/// ```swift
/// FloatingBar(shape: RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous), axis: .vertical) {
///     HStack { transportButtons }
///     HStack { scrubber }
/// }
/// ```
///
/// Under Reduce Transparency the bar is an opaque window-colored shape with a
/// hairline, or the fill `.floatingGlassFallback(_:)` sets around it, such as
/// `.darkStage` over video.
public struct FloatingBar<Content: View, Accessory: View, BarShape: InsettableShape>: View {
    private let shape: BarShape
    private let axis: Axis
    private let spacing: CGFloat
    private let padding: EdgeInsets
    private let tint: Color?
    private let content: Content
    private let accessory: Accessory

    /// The padding inside a horizontal bar: 6 points above and below, 10 at the ends.
    public static var horizontalPadding: EdgeInsets { EdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10) }
    /// The padding inside a vertical bar: 10 points on every side. Inside a
    /// rounded rectangle, round nested shapes to `DMRadius.inner(outer:padding:)`.
    public static var verticalPadding: EdgeInsets { EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10) }

    /// - Parameters:
    ///   - shape: The glass's shape, such as `RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous)`.
    ///   - axis: `.horizontal` lays `content` out in one row; `.vertical` stacks
    ///     it, for several rows or a grid.
    ///   - spacing: Between the items in `content`, and between the bar and its accessories.
    ///   - padding: Inside the glass. Nil uses `horizontalPadding` or `verticalPadding` for `axis`.
    ///   - tint: A glass tint, for bars over very bright or busy content.
    public init(
        shape: BarShape,
        axis: Axis = .horizontal,
        spacing: CGFloat = 8,
        padding: EdgeInsets? = nil,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.shape = shape
        self.axis = axis
        self.spacing = spacing
        self.padding = padding ?? (axis == .horizontal ? Self.horizontalPadding : Self.verticalPadding)
        self.tint = tint
        self.content = content()
        self.accessory = accessory()
    }

    public var body: some View {
        GlassEffectContainer(spacing: spacing) {
            HStack(spacing: spacing) {
                Group {
                    if axis == .horizontal {
                        HStack(spacing: spacing) { content }
                    } else {
                        VStack(spacing: spacing) { content }
                    }
                }
                .padding(padding)
                .frame(minHeight: 40)
                .floatingGlass(in: shape, tint: tint)

                accessory
            }
        }
        .controlSize(.regular)
        .accessibilityElement(children: .contain)
    }
}

extension FloatingBar where BarShape == Capsule {
    /// A capsule bar. See `init(shape:axis:spacing:padding:tint:content:accessory:)`.
    public init(
        axis: Axis = .horizontal,
        spacing: CGFloat = 8,
        padding: EdgeInsets? = nil,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.init(shape: Capsule(), axis: axis, spacing: spacing, padding: padding, tint: tint,
                  content: content, accessory: accessory)
    }
}

extension FloatingBar where Accessory == EmptyView {
    public init(
        shape: BarShape,
        axis: Axis = .horizontal,
        spacing: CGFloat = 8,
        padding: EdgeInsets? = nil,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(shape: shape, axis: axis, spacing: spacing, padding: padding, tint: tint,
                  content: content, accessory: { EmptyView() })
    }
}

extension FloatingBar where Accessory == EmptyView, BarShape == Capsule {
    public init(
        axis: Axis = .horizontal,
        spacing: CGFloat = 8,
        padding: EdgeInsets? = nil,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(shape: Capsule(), axis: axis, spacing: spacing, padding: padding, tint: tint,
                  content: content, accessory: { EmptyView() })
    }
}

/// An icon button inside a `FloatingBar`: no glass of its own, a fill on hover
/// and press, and a dimmed look when disabled. Give it a `Label` so VoiceOver
/// and help have a name.
public struct FloatingBarButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        FloatingBarButton(configuration: configuration)
    }

    private struct FloatingBarButton: View {
        let configuration: Configuration
        @State private var hovering = false
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            configuration.label
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(minWidth: 28, minHeight: 28)
                .padding(.horizontal, 2)
                .contentShape(Capsule())
                .background(Capsule().fill(Color.primary.opacity(fillOpacity)))
                .opacity(isEnabled ? 1 : 0.4)
                .onHover { hovering = $0 }
                .dmAnimation(.snappy, value: hovering)
        }

        private var fillOpacity: Double {
            guard isEnabled else { return 0 }
            if configuration.isPressed { return contrast == .increased ? 0.25 : 0.16 }
            if hovering { return contrast == .increased ? 0.16 : 0.08 }
            return 0
        }
    }
}

extension ButtonStyle where Self == FloatingBarButtonStyle {
    /// An icon button inside a `FloatingBar`.
    public static var floatingBar: FloatingBarButtonStyle { FloatingBarButtonStyle() }
}

#Preview("Floating bar") {
    @Previewable @State var zoom = 1.0
    ZStack(alignment: .bottom) {
        LinearGradient(colors: [.teal, .purple], startPoint: .top, endPoint: .bottom)
        FloatingBar {
            Button("Zoom Out", systemImage: "minus.magnifyingglass") { zoom = max(0.25, zoom / 2) }
                .buttonStyle(.floatingBar)
                .help("Zoom Out")
            Slider(value: $zoom, in: 0.25...4) { Text("Zoom") }
                .labelsHidden()
                .frame(width: 140)
            Button("Zoom In", systemImage: "plus.magnifyingglass") { zoom = min(4, zoom * 2) }
                .buttonStyle(.floatingBar)
                .help("Zoom In")
        } accessory: {
            Button("Zoom to Fit", systemImage: "arrow.up.left.and.arrow.down.right") { zoom = 1 }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .help("Zoom to Fit")
        }
        .padding(DMLayout.overlayMargin)
    }
    .frame(width: 520, height: 320)
}

#Preview("Two-row bar") {
    @Previewable @State var position = 0.4
    ZStack(alignment: .bottom) {
        Color.black
        FloatingBar(shape: RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous), axis: .vertical) {
            HStack(spacing: 14) {
                Button("Previous Frame", systemImage: "backward.frame.fill") {}
                    .buttonStyle(.floatingBar)
                    .help("Previous Frame")
                Button("Play", systemImage: "play.fill") {}
                    .buttonStyle(.floatingBar)
                    .help("Play")
                Button("Next Frame", systemImage: "forward.frame.fill") {}
                    .buttonStyle(.floatingBar)
                    .help("Next Frame")
            }
            HStack(spacing: 12) {
                Text("00:00:04:12").monospacedDigit()
                Slider(value: $position) { Text("Position") }
                    .labelsHidden()
                Text("−00:00:06:00").monospacedDigit()
            }
            .font(.callout)
        }
        .frame(width: 440)
        .environment(\.colorScheme, .dark)
        .padding(DMLayout.overlayMargin)
    }
    .frame(width: 520, height: 320)
}
