import AppKit
import SwiftUI

/// A segmented control whose segments share the full width it is given.
/// SwiftUI's segmented `Picker` on macOS keeps its fitting width, which leaves
/// short pickers stranded in a wide card.
public struct FilledSegments<Value: Hashable>: NSViewRepresentable {
    /// One segment: a title, or a symbol whose title VoiceOver reads and help shows.
    public struct Segment {
        public var value: Value
        public var title: String
        public var symbol: String?
        public var help: String?

        public init(value: Value, title: String, symbol: String? = nil, help: String? = nil) {
            self.value = value
            self.title = title
            self.symbol = symbol
            self.help = help
        }
    }

    private let title: String
    @Binding private var selection: Value
    private let segments: [Segment]
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var controlSize

    /// - Parameter title: The control's name for VoiceOver.
    public init(_ title: String, selection: Binding<Value>, segments: [Segment]) {
        self.title = title
        _selection = selection
        self.segments = segments
    }

    public func makeCoordinator() -> Coordinator { Coordinator() }

    public func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()
        control.segmentDistribution = .fillEqually
        control.trackingMode = .selectOne
        control.target = context.coordinator
        control.action = #selector(Coordinator.changed(_:))
        control.setContentHuggingPriority(.defaultLow, for: .horizontal)
        control.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return control
    }

    public func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.select = { index in
            if segments.indices.contains(index) { selection = segments[index].value }
        }
        control.setAccessibilityLabel(title)
        control.segmentCount = segments.count
        for (index, segment) in segments.enumerated() {
            if let symbol = segment.symbol {
                control.setImage(NSImage(systemSymbolName: symbol, accessibilityDescription: segment.title), forSegment: index)
                control.setLabel("", forSegment: index)
            } else {
                control.setImage(nil, forSegment: index)
                control.setLabel(segment.title, forSegment: index)
            }
            control.setToolTip(segment.help ?? (segment.symbol == nil ? nil : segment.title), forSegment: index)
        }
        control.selectedSegment = segments.firstIndex { $0.value == selection } ?? -1
        control.isEnabled = enabled
        control.controlSize = switch controlSize {
        case .mini: .mini
        case .small: .small
        case .large: .large
        case .extraLarge: .extraLarge
        default: .regular
        }
    }

    public final class Coordinator: NSObject {
        var select: (Int) -> Void = { _ in }
        @objc func changed(_ control: NSSegmentedControl) { select(control.selectedSegment) }
    }
}

#Preview("Filled segments") {
    @Previewable @State var selection = 1
    FilledSegments("Inspector", selection: $selection, segments: [
        .init(value: 0, title: "Style"), .init(value: 1, title: "Motion"), .init(value: 2, title: "Export")
    ])
    .padding()
    .frame(width: 320)
}
