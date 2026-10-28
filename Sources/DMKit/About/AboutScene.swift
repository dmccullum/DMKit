import SwiftUI

/// The About window: a single `Window` with a hidden title bar that you drag by
/// its background, sized to its content, centered, never restored at launch and
/// never minimized, and not listed in the Window menu. It also installs
/// `AboutCommands`, so App › About opens it.
///
/// ```swift
/// AboutScene(links: AboutLinks(website: site, sourceCode: repo)) {
///     PipelineDial()
/// }
/// ```
public struct AboutScene<Signature: View>: Scene {
    private let id: String
    private let info: AppInfo
    private let links: AboutLinks
    private let signature: () -> Signature

    public init(
        id: String = AboutCommands.defaultWindowID,
        info: AppInfo = .main,
        links: AboutLinks = AboutLinks(),
        @ViewBuilder signature: @escaping () -> Signature
    ) {
        self.id = id
        self.info = info
        self.links = links
        self.signature = signature
    }

    public var body: some Scene {
        Window("About \(info.name)", id: id) {
            AboutView(info: info, links: links, signature: signature)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .windowBackgroundDragBehavior(.enabled)
        .restorationBehavior(.disabled)
        .defaultPosition(.center)
        // Keeps “About …” out of the Window menu. AboutCommands is applied outside it so App › About
        // survives; if it ever goes missing, add AboutCommands to the main scene instead.
        .commandsRemoved()
        .commands {
            AboutCommands(appName: info.name, windowID: id)
        }
    }
}

extension AboutScene where Signature == EmptyView {
    public init(id: String = AboutCommands.defaultWindowID, info: AppInfo = .main, links: AboutLinks = AboutLinks()) {
        self.init(id: id, info: info, links: links) { EmptyView() }
    }
}

/// Replaces App › About with an item that opens the window `windowID`.
/// `AboutScene` installs this itself; add it only when you host the About view another way.
public struct AboutCommands: Commands {
    public static let defaultWindowID = "about"

    private let appName: String
    private let windowID: String
    @Environment(\.openWindow) private var openWindow

    public init(appName: String = AppInfo.main.name, windowID: String = AboutCommands.defaultWindowID) {
        self.appName = appName
        self.windowID = windowID
    }

    public var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About \(appName)") {
                openWindow(id: windowID)
            }
        }
    }
}
