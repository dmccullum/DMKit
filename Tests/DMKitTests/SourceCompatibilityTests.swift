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

    @Test func dropTargetKeepsItsShortForm() {
        _ = Color.clear.dropTarget(for: URL.self) { _, _ in true }
        _ = Color.clear.dropTarget(for: URL.self, isTargeted: .constant(false)) { _, _ in true }
        _ = Color.clear.dropTargetOutline(true)
        _ = Color.clear.dropTargetOutline(true, filled: false)
    }

    @Test func floatingBarIsStillACapsuleByDefault() {
        let bar = FloatingBar(spacing: 10) { Text("Zoom") }
        let withAccessory = FloatingBar(tint: .white.opacity(0.08)) { Text("Zoom") } accessory: { Text("Fit") }
        let tray = FloatingBar(shape: RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous), axis: .vertical,
                               padding: EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14)) {
            Text("Row 1")
            Text("Row 2")
        }
        #expect(type(of: bar) == FloatingBar<Text, EmptyView, Capsule>.self)
        #expect(type(of: withAccessory) == FloatingBar<Text, Text, Capsule>.self)
        #expect(type(of: tray) == FloatingBar<TupleView<(Text, Text)>, EmptyView, RoundedRectangle>.self)
    }
}
