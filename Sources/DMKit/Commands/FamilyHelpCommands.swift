import AppKit
import SwiftUI

/// The Help menu every app in the family shows, in this order:
///
/// - “<App> Help” ⌘? opens the hosted guide
/// - “Keyboard Shortcuts”, “Release Notes”, “Report an Issue…”
/// - “Acknowledgements”
///
/// Items without a target are left out. The system keeps its own Help search field.
public struct FamilyHelpCommands: Commands {
    /// Where a Help item goes: a page or file, or something the app does itself
    /// (such as opening a shortcuts window).
    public enum Target {
        case url(URL)
        case action(() -> Void)
    }

    private let appName: String
    private let help: URL
    private let keyboardShortcuts: Target?
    private let releaseNotes: URL?
    private let reportIssue: URL?
    private let acknowledgements: URL?

    /// - Parameters:
    ///   - help: The app's guide page.
    ///   - acknowledgements: Usually a file in the bundle, opened in the user's text viewer.
    public init(
        appName: String = AppInfo.main.name,
        help: URL,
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

    public var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("\(appName) Help") { open(help) }
                .keyboardShortcut("?", modifiers: .command)

            if keyboardShortcuts != nil || releaseNotes != nil || reportIssue != nil {
                Divider()
            }
            if let keyboardShortcuts {
                Button("Keyboard Shortcuts") {
                    switch keyboardShortcuts {
                    case .url(let url): open(url)
                    case .action(let action): action()
                    }
                }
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

    private func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }
}
