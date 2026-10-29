import AppKit
import SwiftUI

/// The Help menu every app in the family shows, in this order:
///
/// - “<App> Help” ⌘? opens the hosted guide, or the app's own Help window
/// - “Keyboard Shortcuts”, “Release Notes”, “Report an Issue…”
/// - “Acknowledgements”
///
/// Items without a target are left out. The system keeps its own Help search field.
///
/// ```swift
/// // A hosted guide:
/// FamilyHelpCommands(help: URL(string: "https://example.com/granular/help")!)
/// // An in-app Help window, from a Commands type that has `openWindow`:
/// FamilyHelpCommands(help: .action { openWindow(id: "help") },
///                    keyboardShortcuts: .action { showHelp(at: .shortcuts) })
/// ```
public struct FamilyHelpCommands: Commands {
    /// Where a Help item goes: a page or file, or something the app does itself
    /// (such as opening its Help or shortcuts window).
    public enum Target {
        case url(URL)
        case action(() -> Void)
    }

    private let appName: String
    private let help: Target
    private let keyboardShortcuts: Target?
    private let releaseNotes: URL?
    private let reportIssue: URL?
    private let acknowledgements: URL?

    /// - Parameters:
    ///   - appName: The name in “<App> Help”. Pass it when the bundle's name isn't
    ///     the one people see, such as an unbundled `swift run` build.
    ///   - help: The app's guide page, or an action that opens its Help window.
    ///   - acknowledgements: Usually a file in the bundle, opened in the user's text viewer.
    public init(
        appName: String = AppInfo.main.name,
        help: Target,
        keyboardShortcuts: Target? = nil,
        releaseNotes: URL? = nil,
        reportIssue: URL? = nil,
        acknowledgements: URL? = nil
    ) {
        self.appName = appName
        self.help = help
        self.keyboardShortcuts = keyboardShortcuts
        self.releaseNotes = releaseNotes
        self.reportIssue = reportIssue
        self.acknowledgements = acknowledgements
    }

    /// - Parameter help: The app's guide page; the same as passing `.url(help)`.
    public init(
        appName: String = AppInfo.main.name,
        help: URL,
        keyboardShortcuts: Target? = nil,
        releaseNotes: URL? = nil,
        reportIssue: URL? = nil,
        acknowledgements: URL? = nil
    ) {
        self.init(appName: appName, help: .url(help), keyboardShortcuts: keyboardShortcuts,
                  releaseNotes: releaseNotes, reportIssue: reportIssue, acknowledgements: acknowledgements)
    }

    public var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("\(appName) Help") { perform(help) }
                .keyboardShortcut("?", modifiers: .command)

            if keyboardShortcuts != nil || releaseNotes != nil || reportIssue != nil {
                Divider()
            }
            if let keyboardShortcuts {
                Button("Keyboard Shortcuts") { perform(keyboardShortcuts) }
            }
            if let releaseNotes {
                Button("Release Notes") { open(releaseNotes) }
            }
            if let reportIssue {
                Button("Report an Issue…") { open(reportIssue) }
            }

            if let acknowledgements {
                Divider()
                Button("Acknowledgements") { open(acknowledgements) }
            }
        }
    }

    private func perform(_ target: Target) {
        switch target {
        case .url(let url): open(url)
        case .action(let action): action()
        }
    }

    private func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }
}
