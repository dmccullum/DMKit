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
/// signature moment, “Version x (build)”, the maker line, the copyright line from
/// Info.plist, and up to three link buttons. `AboutScene` hosts it in a window.
public struct AboutView<Signature: View>: View {
    private let info: AppInfo
    private let links: AboutLinks
    private let signature: Signature
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.openURL) private var openURL

    /// - Parameter signature: One interactive moment that belongs to the app,
    ///   such as Accent's caption reel or Granular's pipeline dial. Pass
    ///   `EmptyView()` until the app has one.
    public init(info: AppInfo = .main, links: AboutLinks = AboutLinks(), @ViewBuilder signature: () -> Signature) {
        self.info = info
        self.links = links
        self.signature = signature()
    }

    public var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)

            Text(info.name)
                .font(.title)
                .fontWeight(.bold)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)

            signature
                .padding(.top, 18)

            VStack(spacing: 4) {
                if let versionLine = info.versionLine {
                    Text(versionLine)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Text("Made with love by Daniel McCullum")
                    .foregroundStyle(contrast == .increased ? .secondary : .tertiary)
                if let copyright = info.copyright {
                    Text(copyright)
                        .foregroundStyle(contrast == .increased ? .secondary : .tertiary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
        .windowMinimizeBehavior(.disabled)
    }
}

extension AboutView where Signature == EmptyView {
    public init(info: AppInfo = .main, links: AboutLinks = AboutLinks()) {
        self.init(info: info, links: links) { EmptyView() }
    }
}

#Preview("About") {
    AboutView(
        info: AppInfo(name: "Pluck", version: "1.2", build: "34",
                      copyright: "Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0."),
        links: AboutLinks(website: URL(string: "https://example.com"),
                          sourceCode: URL(string: "https://example.com/source"))
    ) {
        Text("Signature moment")
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.quaternary, in: .capsule)
    }
}
