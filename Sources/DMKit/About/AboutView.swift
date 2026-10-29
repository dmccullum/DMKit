import AppKit
import SwiftUI

/// The About window's link buttons. Each one shows only when it has a URL.
public struct AboutLinks: Equatable, Sendable {
    public var website: URL?
    public var sourceCode: URL?
    /// Usually a file in the app bundle, such as `Bundle.main.url(forResource: "THIRD_PARTY_NOTICES", withExtension: "txt")`.
    public var acknowledgements: URL?

    public init(website: URL? = nil, sourceCode: URL? = nil, acknowledgements: URL? = nil) {
        self.website = website
        self.sourceCode = sourceCode
        self.acknowledgements = acknowledgements
    }

    /// Titles and URLs in display order, skipping missing ones.
    public var items: [(title: String, url: URL)] {
        [("Website", website), ("Source Code", sourceCode), ("Acknowledgements", acknowledgements)]
            .compactMap { title, url in url.map { (title, $0) } }
    }
}

/// The family About layout, top to bottom: the app icon, the name, the app's
/// signature moment, “Version x (build)”, the maker line, the copyright from
/// Info.plist with one line per sentence, and up to three link buttons. `AboutScene` hosts it in a window.
///
/// Dragging anywhere but the signature, the version line and the link buttons
/// moves the window. The drag comes from a `WindowDragGesture` on a layer behind
/// the content, and the signature's whole frame is hit-testable, so a press in the
/// signature never reaches that layer: a dial or clamp gets every drag that starts
/// on it, whether it uses SwiftUI gestures or an AppKit view. A static signature
/// doesn't move the window either.
///
/// An app whose signature is its icon art, such as Ditto's mark or Squish's
/// clamp, passes `showsIcon: false`; the signature then takes the icon's place
/// above the name. One whose signature already credits the maker, such as
/// Accent's caption reel, passes `showsCredit: false` to drop the maker line.
///
/// A `backdrop` fills the window behind everything, such as Granular's camera
/// metal or Undertone's live gradient. It never takes clicks, so the window still
/// drags from it. The pointer's location over the window, or nil when it's
/// outside, is in the environment as `aboutPointerLocation` for the backdrop and
/// the signature to follow.
public struct AboutView<Signature: View>: View {
    private let info: AppInfo
    private let links: AboutLinks
    private let showsIcon: Bool
    private let showsCredit: Bool
    private let signature: Signature
    private let backdrop: AnyView?
    @State private var pointer: CGPoint?
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.openURL) private var openURL

    /// - Parameters:
    ///   - showsIcon: False hides the app icon and puts the signature in its
    ///     place, for a signature that is the icon art itself.
    ///   - showsCredit: False hides “Made with love by Daniel McCullum”, for a
    ///     signature that already says it.
    ///   - signature: One interactive moment that belongs to the app, such as
    ///     Accent's caption reel or Granular's pipeline dial. Pass `EmptyView()`
    ///     until the app has one.
    ///   - backdrop: Fills the window behind the content and never takes clicks.
    public init(
        info: AppInfo = .main,
        links: AboutLinks = AboutLinks(),
        showsIcon: Bool = true,
        showsCredit: Bool = true,
        backdrop: AnyView? = nil,
        @ViewBuilder signature: () -> Signature
    ) {
        self.info = info
        self.links = links
        self.showsIcon = showsIcon
        self.showsCredit = showsCredit
        self.backdrop = backdrop
        self.signature = signature()
    }

    public var body: some View {
        VStack(spacing: 0) {
            if showsIcon {
                // Text and the icon would otherwise catch presses; letting them through puts
                // them on the drag layer, so the window moves from them as from the background.
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 96, height: 96)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                name
                signatureSlot
                    .padding(.top, 18)
            } else {
                signatureSlot
                name
            }

            VStack(spacing: 4) {
                if let versionLine = info.versionLine {
                    Text(versionLine)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Group {
                    if showsCredit {
                        Text("Made with love by Daniel McCullum")
                    }
                    if !info.copyrightLines.isEmpty {
                        // One line per sentence, so the license never wraps onto a line of its own.
                        Text(info.copyrightLines.joined(separator: "\n"))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundStyle(contrast == .increased ? .secondary : .tertiary)
                .allowsHitTesting(false)
            }
            .font(.callout)
            .padding(.top, 20)

            if !links.items.isEmpty {
                HStack(spacing: 16) {
                    ForEach(links.items, id: \.title) { link in
                        Button(link.title) { openURL(link.url) }
                            .buttonStyle(.link)
                    }
                }
                .font(.callout)
                .padding(.top, 14)
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 36)
        .padding(.bottom, 24)
        .frame(width: 400)
        .background {
            ZStack {
                if let backdrop {
                    backdrop
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(WindowDragGesture())
                    .allowsWindowActivationEvents()
                    .accessibilityHidden(true)
            }
            .ignoresSafeArea()
        }
        .coordinateSpace(Self.pointerSpace)
        .onContinuousHover(coordinateSpace: Self.pointerSpace) { phase in
            switch phase {
            case .active(let location): pointer = location
            case .ended: pointer = nil
            }
        }
        .environment(\.aboutPointerLocation, pointer)
        .windowMinimizeBehavior(.disabled)
    }

    /// The space `aboutPointerLocation` is measured in: the About window's
    /// content. Read a signature's frame in it to compare with the pointer.
    public static var pointerSpace: NamedCoordinateSpace { .named("DMKit.AboutPointer") }

    private var name: some View {
        Text(info.name)
            .font(.title)
            .fontWeight(.bold)
            .padding(.top, 10)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.isHeader)
    }

    private var signatureSlot: some View {
        signature
            // The whole slot takes the press, so none of it moves the window.
            .contentShape(Rectangle())
    }
}

extension EnvironmentValues {
    /// Where the pointer is over the About window, in `AboutView.pointerSpace`
    /// (read a view's frame in that space to compare), or nil when it's outside. Set by `AboutView` for its
    /// backdrop and signature.
    @Entry public var aboutPointerLocation: CGPoint? = nil
}

extension AboutView where Signature == EmptyView {
    public init(info: AppInfo = .main, links: AboutLinks = AboutLinks(), showsIcon: Bool = true, showsCredit: Bool = true) {
        self.init(info: info, links: links, showsIcon: showsIcon, showsCredit: showsCredit) { EmptyView() }
    }
}

#Preview("About") {
    AboutView(
        info: AppInfo(name: "Pluck", version: "1.2", build: "34",
                      copyright: "Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0."),
        links: AboutLinks(website: URL(string: "https://example.com"),
                          sourceCode: URL(string: "https://example.com/source"))
    ) {
        PreviewDial()
    }
}

#Preview("About, signature as icon") {
    AboutView(
        info: AppInfo(name: "Squish", version: "1.0", build: "1",
                      copyright: "Copyright © 2026 Daniel McCullum. Licensed under MIT."),
        links: AboutLinks(sourceCode: URL(string: "https://example.com/source")),
        showsIcon: false
    ) {
        PreviewDial()
    }
}

#Preview("About, credit in the signature") {
    AboutView(
        info: AppInfo(name: "Accent", version: "2.0", build: "12",
                      copyright: "Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0."),
        showsCredit: false
    ) {
        Text("Made with love by Daniel McCullum")
            .font(.title3)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}

/// An interactive signature for the preview: drag around it to turn it. In a
/// window, the drag turns the dial and never moves the window.
private struct PreviewDial: View {
    @State private var angle = Angle.zero

    var body: some View {
        Circle()
            .fill(.quaternary)
            .overlay(alignment: .top) {
                Capsule().fill(Color.accentColor).frame(width: 4, height: 18).padding(.top, 6)
            }
            .rotationEffect(angle)
            .frame(width: 88, height: 88)
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let center = CGPoint(x: 44, y: 44)
                angle = .radians(atan2(drag.location.x - center.x, center.y - drag.location.y))
            })
            .accessibilityLabel("Dial")
    }
}
