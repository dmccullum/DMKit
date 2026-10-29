import SwiftUI

/// The About window: a single `Window` with a hidden title bar that you drag by
/// anything but its signature (see `AboutView`), sized to its content, centered, never restored at launch and
/// never minimized, and not listed in the Window menu.
///
/// It doesn't add App › About itself. Put `AboutCommands()` in the main scene's
/// `.commands`, so the menu item doesn't depend on a scene whose commands are removed:
///
/// ```swift
/// WindowGroup { ContentView() }
///     .commands { AboutCommands() }
///
/// AboutScene(links: AboutLinks(website: site, sourceCode: repo)) {
///     PipelineDial()
/// }
/// ```
public struct AboutScene<Signature: View>: Scene {
    private let id: String
    private let info: AppInfo
    private let links: AboutLinks
    private let showsIcon: Bool
    private let showsCredit: Bool
    private let backdrop: AnyView?
    private let signature: () -> Signature

    /// - Parameters:
    ///   - id: The window's id; pass the same one to `AboutCommands`.
    ///   - appName: The name to show in place of `info.name`, such as “Tally” for
    ///     an unbundled build whose executable is “TallyApp”. Nil keeps `info.name`.
    ///   - info: The name, version and copyright, read from Info.plist by default.
    ///   - showsIcon: False hides the app icon and puts the signature in its
    ///     place, for a signature that is the icon art itself (Ditto, Squish).
    ///   - showsCredit: False hides “Made with love by Daniel McCullum”, for a
    ///     signature that already says it (Accent's caption reel).
    ///   - backdrop: Fills the window behind the content and never takes clicks,
    ///     such as Granular's camera metal. Wrap it in `AnyView`.
    public init(
        id: String = AboutCommands.defaultWindowID,
        appName: String? = nil,
        info: AppInfo = .main,
        links: AboutLinks = AboutLinks(),
        showsIcon: Bool = true,
        showsCredit: Bool = true,
        backdrop: AnyView? = nil,
        @ViewBuilder signature: @escaping () -> Signature
    ) {
        self.backdrop = backdrop
        self.id = id
        self.info = info.named(appName)
        self.links = links
        self.showsIcon = showsIcon
        self.showsCredit = showsCredit
        self.signature = signature
    }

    public var body: some Scene {
        Window("About \(info.name)", id: id) {
            AboutView(info: info, links: links, showsIcon: showsIcon, showsCredit: showsCredit, backdrop: backdrop, signature: signature)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        // AboutView drags the window with a WindowDragGesture on a layer behind everything but
        // the signature. With background dragging the system decides what counts as background,
        // which could include parts of a signature that draw without gestures of their own.
        .windowBackgroundDragBehavior(.disabled)
        .restorationBehavior(.disabled)
        .defaultPosition(.center)
        // Keeps “About …” out of the Window menu. SwiftUI documents `commandsRemoved()` as excluding
        // “any commands defined by its children”, which says nothing about `.commands` applied after
        // it, so App › About comes from AboutCommands in the main scene instead.
        .commandsRemoved()
    }
}

extension AboutScene where Signature == EmptyView {
    public init(
        id: String = AboutCommands.defaultWindowID,
        appName: String? = nil,
        info: AppInfo = .main,
        links: AboutLinks = AboutLinks(),
        showsIcon: Bool = true,
        showsCredit: Bool = true
    ) {
        self.init(id: id, appName: appName, info: info, links: links, showsIcon: showsIcon, showsCredit: showsCredit) {
            EmptyView()
        }
    }
}

/// Replaces App › About with “About <App>”, which opens the window `windowID`.
/// Add it to the main scene's `.commands`; `AboutScene` doesn't install it.
/// Pass the same `windowID` you gave `AboutScene`, if you gave it one.
public struct AboutCommands: Commands {
    public static let defaultWindowID = "about"

    private let appName: String
    private let windowID: String
    @Environment(\.openWindow) private var openWindow

    /// - Parameter appName: The name in “About <App>”; pass the same name you give `AboutScene`.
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
