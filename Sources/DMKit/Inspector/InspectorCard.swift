import SwiftUI

/// A rounded group of related inspector controls under a header row: an
/// optional symbol, the title, then trailing controls (a `CardResetButton`, a
/// switch). Cards keep sliders full width, which a grouped Form's label column
/// doesn't. Flat, never glass; the hairline rises under Increase Contrast.
///
/// A card whose effect can be switched off passes `isActive`. Off, the symbol
/// and title turn secondary and the fill goes, leaving the hairline, so off
/// cards recede beside on ones. On, the symbol takes the accent color. Every
/// card in one inspector has a symbol or none does.
public struct InspectorCard<Trailing: View, Content: View>: View {
    private let title: String
    private let systemImage: String?
    private let isActive: Bool
    private let trailing: Trailing
    private let content: Content

    public init(
        _ title: String,
        systemImage: String? = nil,
        isActive: Bool = true,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isActive = isActive
        self.trailing = trailing()
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: DMRadius.medium, style: .continuous)
        VStack(alignment: .leading, spacing: DMLayout.cardSpacing) {
            HStack(spacing: 8) {
                if let systemImage {
                    CardSymbol(systemImage: systemImage, isActive: isActive)
                }
                Text(title)
                    .fontWeight(.semibold)
                    .foregroundStyle(isActive ? .primary : .secondary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                trailing
            }
            .frame(minHeight: 22)
            content
        }
        .padding(DMLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(isActive ? DMStroke.fillOpacity : 0), in: shape)
        .dmHairline(shape)
        .containerShape(shape)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

extension InspectorCard where Content == EmptyView {
    /// A one-row card: the title and a trailing control.
    public init(
        _ title: String,
        systemImage: String? = nil,
        isActive: Bool = true,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.init(title, systemImage: systemImage, isActive: isActive, trailing: trailing, content: { EmptyView() })
    }
}

/// A card header's symbol at the title's size and weight, centered in a
/// 20-point column so the titles line up. A symbol wider than 18 points
/// (mountains, a horizon) shrinks to fit, so it weighs the same as the rest.
private struct CardSymbol: View {
    let systemImage: String
    let isActive: Bool

    @State private var naturalWidth: CGFloat = 0
    private let maximumWidth: CGFloat = 18

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 13, weight: .medium))
            .fixedSize()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { naturalWidth = $0 }
            .scaleEffect(naturalWidth > maximumWidth ? maximumWidth / naturalWidth : 1)
            .frame(width: 20)
            .foregroundStyle(isActive ? Color.accentColor : Color.secondary)
            .accessibilityHidden(true)
    }
}

/// The card header's reset button. Put the same command in the menu bar too.
public struct CardResetButton: View {
    private let title: String
    private let action: () -> Void

    /// - Parameter title: What the button does, read by VoiceOver and shown as help, such as “Reset Font”.
    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Label(title, systemImage: "arrow.counterclockwise")
                .labelStyle(.iconOnly)
                .imageScale(.small)
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
        .help(title)
    }
}

/// A title over a control, for segmented pickers that share a row.
public struct StackedControl<Content: View>: View {
    private let title: String
    private let content: Content

    public init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).accessibilityHidden(true)
            content
        }
    }
}

#Preview("Inspector cards") {
    InspectorCardsPreview()
}

private struct InspectorCardsPreview: View {
    @State private var size = 1.0
    @State private var tracking = 0.0
    @State private var weight = "Bold"
    @State private var align = "Center"
    @State private var shadow = false

    var body: some View {
        ScrollView {
            VStack(spacing: DMLayout.inspectorSpacing) {
                InspectorCard("Font", systemImage: "textformat") {
                    CardResetButton("Reset Font") { size = 1; tracking = 0 }
                } content: {
                    InspectorSlider("Size", value: size, in: 0.6...1.8, default: 1, format: .percent,
                                    preview: { size = $0 }, commit: {})
                    InspectorSlider("Tracking", value: tracking, in: -1...1, default: 0,
                                    format: .proportion(in: -1...1), preview: { tracking = $0 }, commit: {})
                    HStack(spacing: 12) {
                        StackedControl("Weight") {
                            FilledSegments("Weight", selection: $weight, segments: [
                                .init(value: "Regular", title: "Regular"), .init(value: "Bold", title: "Bold")
                            ])
                        }
                        StackedControl("Alignment") {
                            FilledSegments("Alignment", selection: $align, segments: [
                                .init(value: "Left", title: "Left", symbol: "text.alignleft"),
                                .init(value: "Center", title: "Center", symbol: "text.aligncenter"),
                                .init(value: "Right", title: "Right", symbol: "text.alignright")
                            ])
                        }
                    }
                }
                InspectorCard("Shadow", systemImage: "shadow", isActive: shadow) {
                    Toggle("Shadow", isOn: $shadow).labelsHidden().toggleStyle(.switch)
                }
            }
            .padding(DMLayout.inspectorPadding)
        }
        .frame(width: 300, height: 420)
    }
}
