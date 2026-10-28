import SwiftUI

/// A short message about something that just happened or is happening, shown in
/// a glass capsule over the content by `.statusCapsule(_:)`. The family uses it
/// in place of toasts and banners.
///
/// Statuses are never errors. When something fails, present an alert titled with
/// what failed (“Couldn’t Export Image”) and say why in its message, so the
/// failure can't scroll away unread.
public struct StatusMessage: Identifiable, Equatable {
    public enum Kind: Equatable, Sendable {
        /// Something that just happened: “Copied Frame”, “Exported 12 Images”.
        case message
        /// Work under way, shown with a spinner until replaced or cleared: “Rendering full-size image”.
        case progress
    }

    /// A button in the capsule, such as “Show in Finder”, “Undo” or “Cancel”.
    public struct Action {
        public var title: String
        public var perform: () -> Void

        public init(_ title: String, perform: @escaping () -> Void) {
            self.title = title
            self.perform = perform
        }
    }

    /// The shortest time a message stays up, in seconds.
    public static let minimumDuration: TimeInterval = 4

    public let id = UUID()
    public var text: String
    public var kind: Kind
    public var action: Action?

    public init(_ text: String, action: Action? = nil) {
        self.text = text
        self.kind = .message
        self.action = action
    }

    /// Work under way. Clear it, or replace it with the result, when the work ends.
    public static func progress(_ text: String, cancel: Action? = nil) -> StatusMessage {
        var status = StatusMessage(text, action: cancel)
        status.kind = .progress
        return status
    }

    /// Plain messages leave on their own. One with a button stays until the next
    /// status replaces it or the button is used, and progress stays until cleared.
    public var dismissesAutomatically: Bool {
        kind == .message && action == nil
    }

    /// How long a plain message stays up: at least `minimumDuration`, and longer
    /// for long messages, at about three words a second.
    public var displayDuration: TimeInterval {
        let words = text.split(whereSeparator: \.isWhitespace).count
        return max(Self.minimumDuration, Double(words) / 3)
    }

    public static func == (lhs: StatusMessage, rhs: StatusMessage) -> Bool {
        lhs.id == rhs.id
    }
}

/// A countdown that stops while the pointer rests on the capsule.
struct StatusCountdown: Equatable {
    /// Time left before dismissal, as of `resumedAt`.
    private(set) var remaining: TimeInterval
    private(set) var resumedAt: Date?
    /// Time given back after the pointer leaves, so a message doesn't vanish the moment it's let go.
    static let minimumAfterHover: TimeInterval = 1.5

    init(duration: TimeInterval, startingAt start: Date) {
        remaining = duration
        resumedAt = start
    }

    var isPaused: Bool { resumedAt == nil }

    mutating func pause(at date: Date) {
        guard let resumedAt else { return }
        remaining = max(0, remaining - date.timeIntervalSince(resumedAt))
        self.resumedAt = nil
    }

    mutating func resume(at date: Date) {
        guard resumedAt == nil else { return }
        remaining = max(remaining, Self.minimumAfterHover)
        resumedAt = date
    }

    /// Seconds until dismissal from `date`, or nil while paused.
    func timeLeft(at date: Date) -> TimeInterval? {
        guard let resumedAt else { return nil }
        return max(0, remaining - date.timeIntervalSince(resumedAt))
    }
}

extension View {
    /// Shows `status` in a glass capsule over this view, posts it to VoiceOver,
    /// and clears it when it has been up long enough. Setting a new status
    /// replaces the one showing.
    public func statusCapsule(_ status: Binding<StatusMessage?>, alignment: Alignment = .bottom) -> some View {
        modifier(StatusCapsuleModifier(status: status, alignment: alignment))
    }
}

private struct StatusCapsuleModifier: ViewModifier {
    @Binding var status: StatusMessage?
    let alignment: Alignment

    @State private var countdown: StatusCountdown?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: alignment) {
                ZStack {
                    if let status {
                        StatusCapsuleView(status: status) {
                            status.action?.perform()
                            dismiss(status.id)
                        }
                        .onHover(perform: hover)
                        .id(status.id)
                        .transition(DMMotion.transition(edgeTransition, reduceMotion: reduceMotion))
                    }
                }
                .padding(DMLayout.overlayMargin)
                .animation(DMMotion.smooth.animation(reduceMotion: reduceMotion), value: status?.id)
            }
            .onChange(of: status?.id, initial: true) {
                guard let status else {
                    countdown = nil
                    return
                }
                countdown = status.dismissesAutomatically
                    ? StatusCountdown(duration: status.displayDuration, startingAt: .now)
                    : nil
                AccessibilityNotification.Announcement(status.text).post()
            }
            .task(id: countdown) {
                guard let id = status?.id, let left = countdown?.timeLeft(at: .now) else { return }
                try? await Task.sleep(for: .seconds(left))
                guard !Task.isCancelled else { return }
                dismiss(id)
            }
    }

    private var edgeTransition: AnyTransition {
        let edge: Edge = alignment.vertical == .top ? .top : .bottom
        return .move(edge: edge).combined(with: .opacity)
    }

    private func hover(_ isHovering: Bool) {
        if isHovering {
            countdown?.pause(at: .now)
        } else {
            countdown?.resume(at: .now)
        }
    }

    private func dismiss(_ id: StatusMessage.ID) {
        guard status?.id == id else { return }
        status = nil
    }
}

/// The capsule itself: a spinner for progress, the message, and an optional
/// plain button. Glass over content; opaque under Reduce Transparency.
public struct StatusCapsuleView: View {
    private let status: StatusMessage
    private let performAction: () -> Void

    public init(status: StatusMessage, performAction: @escaping () -> Void) {
        self.status = status
        self.performAction = performAction
    }

    public var body: some View {
        HStack(spacing: 10) {
            if status.kind == .progress {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityHidden(true)
            }
            Text(status.text)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if let action = status.action {
                // A plain button: a glass button inside the glass capsule would be glass on glass.
                Button(action.title, action: performAction)
                    .buttonStyle(.borderless)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentColor)
            }
        }
        .font(.callout)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .frame(minHeight: 34)
        .floatingGlass(in: Capsule())
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(status.text)
        .accessibilityAddTraits(status.kind == .progress ? .updatesFrequently : [])
    }
}

#Preview("Message with action") {
    StatusCapsulePreview(status: StatusMessage("Exported “Dusk.png”", action: .init("Show in Finder") {}))
}

#Preview("Progress") {
    StatusCapsulePreview(status: .progress("Rendering full-size image", cancel: .init("Cancel") {}))
}

private struct StatusCapsulePreview: View {
    @State var status: StatusMessage?

    var body: some View {
        LinearGradient(colors: [.indigo, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
            .frame(width: 480, height: 300)
            .statusCapsule($status)
            .overlay(alignment: .top) {
                Button("Show Status") { status = StatusMessage("Copied Frame") }
                    .padding()
            }
    }
}
