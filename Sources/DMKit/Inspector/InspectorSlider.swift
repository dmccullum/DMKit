import AppKit
import SwiftUI

/// Title and value on one line over a full-width slider.
///
/// - Dragging calls `preview` with each value and `commit` once on release, so
///   the app can register one undo step per gesture.
/// - Double-click the title or the slider to put back `defaultValue`, which a
///   tick marks under the track.
/// - Click the value to type an exact one: Return commits, Esc cancels, and
///   something that isn't a number beeps.
/// - ← and → nudge by one step while the slider has focus, ⇧ by ten. A burst of
///   nudges commits once, when the keys stop or focus moves on.
/// - VoiceOver can adjust it, and has a “Reset to Default” action.
///
/// Typed values, resets and VoiceOver adjustments each call `preview` then `commit`.
public struct InspectorSlider: View {
    private let title: String
    private let value: Double
    private let range: ClosedRange<Double>
    private let defaultValue: Double?
    private let format: SliderValueFormat
    private let snapsToStep: Bool
    private let preview: (Double) -> Void
    private let commit: () -> Void

    @State private var typedValue: String?
    @State private var pendingCommit: Task<Void, Never>?
    @FocusState private var isTyping: Bool
    @FocusState private var isSliderFocused: Bool
    @Environment(\.isEnabled) private var isEnabled

    /// Seconds after the last nudge before it commits.
    static let nudgeCommitDelay: Duration = .milliseconds(600)

    /// - Parameters:
    ///   - default: The value double-clicking restores and the tick marks; nil for neither.
    ///   - snapsToStep: Whether dragging rounds to `format.step`.
    public init(
        _ title: String,
        value: Double,
        in range: ClosedRange<Double>,
        default defaultValue: Double? = nil,
        format: SliderValueFormat? = nil,
        snapsToStep: Bool = false,
        preview: @escaping (Double) -> Void,
        commit: @escaping () -> Void
    ) {
        self.title = title
        self.value = value
        self.range = range
        self.defaultValue = defaultValue
        self.format = format ?? .proportion(in: range)
        self.snapsToStep = snapsToStep
        self.preview = preview
        self.commit = commit
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                // The double-click lives on the title alone, so a click on the
                // value isn't held back waiting for a second one.
                HStack {
                    Text(title)
                    Spacer(minLength: 8)
                }
                .contentShape(Rectangle())
                .onTapGesture(count: 2, perform: resetToDefault)
                .help(defaultValue == nil ? "" : "Double-click to reset")
                .accessibilityHidden(true)
                readout
            }

            Slider(value: sliderValue, in: range, label: { Text(title) }, onEditingChanged: { editing in
                if editing {
                    flushPendingCommit()
                } else {
                    commit()
                }
            })
            .labelsHidden()
            .background {
                if let defaultValue {
                    DefaultValueTick(fraction: SliderValueFormat.fraction(of: defaultValue, in: range))
                }
            }
            .background(DoubleClickWatcher.Representable(perform: resetToDefault))
            .focused($isSliderFocused)
            .onChange(of: isSliderFocused) { _, focused in
                if !focused { flushPendingCommit() }
            }
            .onKeyPress(keys: [.leftArrow, .rightArrow]) { press in
                let direction: Double = press.key == .leftArrow ? -1 : 1
                nudge(by: direction * (press.modifiers.contains(.shift) ? 10 : 1))
                return .handled
            }
            .accessibilityLabel(title)
            .accessibilityValue(format.accessibilityText(for: value))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: set(format.stepped(value, by: 1, in: range))
                case .decrement: set(format.stepped(value, by: -1, in: range))
                @unknown default: break
                }
            }
            .accessibilityActions {
                if defaultValue != nil {
                    Button("Reset to Default", action: resetToDefault)
                }
            }
        }
        .onDisappear(perform: flushPendingCommit)
    }

    @ViewBuilder private var readout: some View {
        if typedValue != nil {
            TextField(title, text: typedText)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 52)
                .padding(.horizontal, 4)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                .focused($isTyping)
                .task { isTyping = true }
                .background(EndEditingOnOutsideClick())
                .onSubmit(commitTypedValue)
                .onExitCommand { typedValue = nil }
                .onChange(of: isTyping) { _, typing in
                    // Moving on keeps what was typed, as in any Mac field.
                    if !typing { commitTypedValue() }
                }
                .accessibilityLabel(title)
        } else {
            Button {
                guard isEnabled else { return }
                flushPendingCommit()
                typedValue = format.editingText(for: value)
            } label: {
                Text(format.text(for: value))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .pointerStyle(.horizontalText)
            .help("Click to type a value")
            .accessibilityLabel("\(title) Value")
            .accessibilityValue(format.accessibilityText(for: value))
            .accessibilityHint("Type an exact value")
        }
    }

    private var sliderValue: Binding<Double> {
        Binding {
            value
        } set: { newValue in
            preview(snapsToStep ? format.snapped(newValue, in: range) : newValue)
        }
    }

    private var typedText: Binding<String> {
        Binding { typedValue ?? "" } set: { typedValue = $0 }
    }

    /// A discrete change: one preview, one commit.
    private func set(_ newValue: Double) {
        flushPendingCommit()
        preview(newValue)
        commit()
    }

    private func resetToDefault() {
        guard isEnabled, let defaultValue else { return }
        set(defaultValue)
    }

    private func nudge(by steps: Double) {
        guard isEnabled else { return }
        preview(format.stepped(value, by: steps, in: range))
        pendingCommit?.cancel()
        pendingCommit = Task {
            try? await Task.sleep(for: Self.nudgeCommitDelay)
            guard !Task.isCancelled else { return }
            pendingCommit = nil
            commit()
        }
    }

    /// Commits nudges that haven't been committed yet.
    private func flushPendingCommit() {
        guard let pending = pendingCommit else { return }
        pending.cancel()
        pendingCommit = nil
        commit()
    }

    private func commitTypedValue() {
        guard let text = typedValue else { return }
        typedValue = nil
        guard let typed = format.storedValue(from: text, in: range) else {
            if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                NSSound.beep()
            }
            return
        }
        set(typed)
    }
}

/// A small mark under the track at the default value, covered by the knob when
/// the slider sits there.
private struct DefaultValueTick: View {
    let fraction: Double
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        GeometryReader { proxy in
            // The knob's center travels between half its width from either end.
            let inset: CGFloat = 10
            Capsule()
                .fill(contrast == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .frame(width: 2, height: 3)
                .position(x: inset + (proxy.size.width - inset * 2) * fraction, y: proxy.size.height / 2 + 6)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Ends typing in a field when the next click lands anywhere else, which AppKit
/// doesn't do by itself for clicks on content that can't take focus.
private struct EndEditingOnOutsideClick: NSViewRepresentable {
    func makeNSView(context: Context) -> WatchingView { WatchingView() }
    func updateNSView(_ view: WatchingView, context: Context) {}

    final class WatchingView: NSView {
        private var monitor: Any?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                MainActor.assumeIsolated {
                    guard let self, let window = self.window, event.window === window else { return }
                    if !self.bounds.contains(self.convert(event.locationInWindow, from: nil)) {
                        // Giving up first responder commits the field.
                        window.makeFirstResponder(nil)
                    }
                }
                return event
            }
        }
    }
}

#Preview("Inspector slider") {
    @Previewable @State var exposure = 0.3
    @Previewable @State var commits = 0
    VStack(alignment: .leading, spacing: 12) {
        InspectorSlider("Exposure", value: exposure, in: -2...2, default: 0,
                        format: SliderValueFormat(fractionDigits: 1, isSigned: true, unit: .stops, step: 0.1),
                        preview: { exposure = $0 }, commit: { commits += 1 })
        Text("Commits: \(commits)").foregroundStyle(.secondary)
    }
    .padding()
    .frame(width: 280)
}
