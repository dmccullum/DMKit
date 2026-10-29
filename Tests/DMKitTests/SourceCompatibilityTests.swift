import Foundation
import SwiftUI
import Testing
@testable import DMKit

/// Call sites the apps already use, kept compiling as the API grows. Each test
/// passes by building.
@Suite("Source compatibility")
struct SourceCompatibilityTests {
    @Test func helpTakesAURLOrATarget() {
        let guide = URL(string: "https://example.com/help")!
        _ = FamilyHelpCommands(help: guide, keyboardShortcuts: .url(guide), reportIssue: guide)
        _ = FamilyHelpCommands(appName: "Ditto", help: .action {}, keyboardShortcuts: .action {})
        _ = FamilyHelpCommands(help: .url(guide))
    }
}
