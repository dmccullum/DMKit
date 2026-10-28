import SwiftUI

/// A capsule glass bar for controls over content: a transport, a zoom bar, a
/// color tray. Regular control size, the same inner padding everywhere, and no
/// shadow or stroke on the glass. The bar itself never takes `.interactive()`,
/// so a slider or scrubber inside it doesn't make the whole bar flex.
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
/// Under Reduce Transparency the bar is an opaque window-colored capsule.
public struct FloatingBar<Content: View, Accessory: View>: View {
    private let spacing: CGFloat
    private let tint: Color?
    private let content: Content
    private let accessory: Accessory

    /// - Parameter tint: A glass tint, for bars over very bright or busy content.
    public init(
        spacing: CGFloat = 8,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.spacing = spacing
        self.tint = tint
        self.content = content()
        self.accessory = accessory()
    }

    public var body: some View {
        GlassEffectContainer(spacing: spacing) {
            HStack(spacing: spacing) {
                HStack(spacing: spacing) {
                    content
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(minHeight: 40)
                .floatingGlass(in: Capsule(), tint: tint)

                accessory
            }
        }
        .controlSize(.regular)
        .accessibilityElement(children: .contain)
    }
}

extension FloatingBar where Accessory == EmptyView {
    public init(spacing: CGFloat = 8, tint: Color? = nil, @ViewBuilder content: () -> Content) {
        self.init(spacing: spacing, tint: tint, content: content, accessory: { EmptyView() })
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
