import Foundation
import Testing
@testable import DMKit

@Suite("Recent items")
struct RecentItemsTests {
    private func item(_ path: String) -> RecentItem {
        RecentItem(url: URL(fileURLWithPath: path), bookmark: nil)
    }

    @Test func addingMovesToFrontWithoutDuplicates() {
        let list = [item("/a/One.mov"), item("/a/Two.mov"), item("/a/Three.mov")]
        let result = RecentItems.adding(item("/a/Two.mov"), to: list, limit: 10)
        #expect(result.map(\.url.lastPathComponent) == ["Two.mov", "One.mov", "Three.mov"])
    }

    @Test func addingKeepsLimit() {
        let list = (1...10).map { item("/a/\($0).png") }
        let result = RecentItems.adding(item("/a/new.png"), to: list, limit: 10)
        #expect(result.count == 10)
        #expect(result.first?.url.lastPathComponent == "new.png")
        #expect(result.last?.url.lastPathComponent == "9.png")
        #expect(RecentItems.adding(item("/a/x.png"), to: list, limit: 0).isEmpty)
    }

    @Test func itemsMatchByStandardizedPath() {
        #expect(item("/a/b/../One.mov") == item("/a/One.mov"))
    }

    @Test func prunedDropsMissingFilesAndRepeats() {
        let list = [item("/a/One.mov"), item("/gone/Two.mov"), item("/a/One.mov"), item("/a/Three.mov")]
        let result = RecentItems.pruned(list) { !$0.path.hasPrefix("/gone") }
        #expect(result.map(\.url.path) == ["/a/One.mov", "/a/Three.mov"])
    }

    @Test func uniqueNamesStayPlain() {
        let urls = [URL(fileURLWithPath: "/Users/d/Clip.mov"), URL(fileURLWithPath: "/Users/d/Other.mov")]
        #expect(RecentItems.menuTitles(for: urls) == ["Clip.mov", "Other.mov"])
    }

    @Test func sharedNamesGetTheirFolder() {
        let urls = [
            URL(fileURLWithPath: "/Volumes/Card/Day 1/Clip.mov"),
            URL(fileURLWithPath: "/Volumes/Card/Day 2/Clip.mov"),
            URL(fileURLWithPath: "/Volumes/Card/Notes.txt")
        ]
        #expect(RecentItems.menuTitles(for: urls) == ["Clip.mov — Day 1", "Clip.mov — Day 2", "Notes.txt"])
    }

    @Test func matchingFoldersReachFurtherUp() {
        let urls = [
            URL(fileURLWithPath: "/Shoots/Spring/Day 1/Clip.mov"),
            URL(fileURLWithPath: "/Shoots/Summer/Day 1/Clip.mov"),
            URL(fileURLWithPath: "/Shoots/Summer/Day 2/Clip.mov")
        ]
        #expect(RecentItems.menuTitles(for: urls) == [
            "Clip.mov — Spring/Day 1",
            "Clip.mov — Summer/Day 1",
            "Clip.mov — Day 2"
        ])
    }

    @Test func storeNotesPrunesAndPersists() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("DMKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let kept = folder.appendingPathComponent("Kept.png")
        let deleted = folder.appendingPathComponent("Deleted.png")
        try Data([1]).write(to: kept)
        try Data([2]).write(to: deleted)

        let suite = "DMKitTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let recents = RecentItems(key: "recents", defaults: defaults, mirrorsToDocumentController: false)
        recents.note(kept)
        recents.note(deleted)
        #expect(recents.items.map(\.url.lastPathComponent) == ["Deleted.png", "Kept.png"])
        #expect(recents.items.allSatisfy { $0.bookmark != nil })

        try FileManager.default.removeItem(at: deleted)
        recents.prune()
        #expect(recents.items.map(\.url.lastPathComponent) == ["Kept.png"])

        let reloaded = RecentItems(key: "recents", defaults: defaults, mirrorsToDocumentController: false)
        #expect(reloaded.items.map(\.url.lastPathComponent) == ["Kept.png"])

        reloaded.remove(try #require(reloaded.items.first))
        #expect(RecentItems(key: "recents", defaults: defaults, mirrorsToDocumentController: false).items.isEmpty)
    }
}

@Suite("Security scope")
struct SecurityScopeTests {
    @Test func runsTheBodyAndPassesItsResultAndErrors() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
        #expect(url.withSecurityScope { 42 } == 42)

        struct Failure: Error {}
        #expect(throws: Failure.self) {
            try url.withSecurityScope { throw Failure() }
        }
    }
}
