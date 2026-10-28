import SwiftUI

/// A rounded group of related inspector controls under a header row: the title,
/// then trailing controls (a `CardResetButton`, a switch). Cards keep sliders
/// full width, which a grouped Form's label column doesn't. Flat, never glass;
/// the hairline rises under Increase Contrast.
public struct InspectorCard<Trailing: View, Content: View>: View {
    private let title: String
    private let trailing: Trailing
    private let content: Content

    public init(_ title: String, @ViewBuilder trailing: () -> Trailing, @ViewBuilder content: () -> Content) {
        self.title = title
        self.trailing = trailing()
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: DMRadius.medium, style: .continuous)
        VStack(alignment: .leading, spacing: DMLayout.cardSpacing) {
            HStack(spacing: 8) {
                Text(title).fontWeight(.semibold).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                trailing
            }
            .frame(minHeight: 22)
            content
        }
        .padding(DMLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(DMStroke.fillOpacity), in: shape)
        .dmHairline(shape)
        .containerShape(shape)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

extension InspectorCard where Content == EmptyView {
    /// A one-row card: the title and a trailing control.
    public init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.init(title, trailing: trailing, content: { EmptyView() })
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

    var body: some View {
        ScrollView {
            VStack(spacing: DMLayout.inspectorSpacing) {
                InspectorCard("Font") {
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
                InspectorCard("Shadow") { Toggle("Shadow", isOn: .constant(true)).labelsHidden().toggleStyle(.switch) }
            }
            .padding(DMLayout.inspectorPadding)
        }
        .frame(width: 300, height: 420)
    }
}
