import AppKit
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
        /// The button's tooltip, such as the shortcut that does the same thing (“⇧⌘R”).
        public var help: String?
        public var perform: () -> Void

        public init(_ title: String, help: String? = nil, perform: @escaping () -> Void) {
            self.title = title
            self.help = help
            self.perform = perform
        }
    }

    /// Something shown before the text. A progress status shows its spinner instead.
    public enum Leading {
        /// A symbol or small image at the text's size, such as `Image(systemName: "checkmark.circle")`.
        case image(Image)
        /// A picture of the result, such as a saved frame, fitted into
        /// `thumbnailSize` with small rounded corners.
        case thumbnail(NSImage)
    }

    /// The box a `.thumbnail` is fitted into, in points.
    public static let thumbnailSize = CGSize(width: 40, height: 24)

    /// The shortest time a message stays up, in seconds.
    public static let minimumDuration: TimeInterval = 4

    public let id = UUID()
    public var text: String
    public var kind: Kind
    public var leading: Leading?
    public var action: Action?

    public init(_ text: String, leading: Leading? = nil, action: Action? = nil) {
        self.text = text
        self.kind = .message
        self.leading = leading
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

/// The capsule itself: a spinner for progress or the status's leading image or
/// thumbnail, the message, and an optional plain button. Glass over content;
/// opaque under Reduce Transparency.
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
            } else if let leading = status.leading {
                LeadingView(leading: leading)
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
                    .help(action.help ?? "")
            }
        }
        .font(.callout)
        .padding(.leading, showsThumbnail ? 6 : 16)
        .padding(.trailing, 16)
        // A thumbnail fills the capsule's height, less an even margin.
        .padding(.vertical, showsThumbnail ? 5 : 9)
        .frame(minHeight: 34)
        .floatingGlass(in: Capsule())
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(status.text)
        .accessibilityAddTraits(status.kind == .progress ? .updatesFrequently : [])
    }

    private var showsThumbnail: Bool {
        guard status.kind == .message, case .thumbnail = status.leading else { return false }
        return true
    }

    private struct LeadingView: View {
        let leading: StatusMessage.Leading

        var body: some View {
            switch leading {
            case .image(let image):
                image
                    .imageScale(.medium)
            case .thumbnail(let image):
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .frame(maxWidth: StatusMessage.thumbnailSize.width, maxHeight: StatusMessage.thumbnailSize.height)
            }
        }
    }
}

#Preview("Message with action") {
    StatusCapsulePreview(status: StatusMessage("Exported “Dusk.png”", action: .init("Show in Finder") {}))
}

#Preview("Message with thumbnail") {
    StatusCapsulePreview(status: StatusMessage(
        "Saved “Frame 0412.png”",
        leading: .thumbnail(previewFrame),
        action: .init("Show in Finder", help: "⇧⌘R") {}
    ))
}

#Preview("Message with symbol") {
    StatusCapsulePreview(status: StatusMessage("Copied Frame", leading: .image(Image(systemName: "checkmark.circle"))))
}

/// A 16:9 stand-in for a saved video frame.
@MainActor private let previewFrame = NSImage(size: NSSize(width: 160, height: 90), flipped: false) { rect in
    NSGradient(starting: .systemOrange, ending: .systemPurple)?.draw(in: rect, angle: 30)
    return true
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
