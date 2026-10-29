import AppKit
import Observation
import SwiftUI

/// A recently opened file and a bookmark to it, so a sandboxed relaunch can open
/// it again and a moved file is still found.
nonisolated public struct RecentItem: Codable, Hashable, Identifiable, Sendable {
    public let url: URL
    public let bookmark: Data?

    public var id: URL { url }

    /// Call while the app still has access to `url`, such as right after the user opens it.
    public init(url: URL) {
        self.url = url
        bookmark = (try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil))
            ?? (try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil))
    }

    public init(url: URL, bookmark: Data?) {
        self.url = url
        self.bookmark = bookmark
    }

    /// The file wherever it has moved to, or the saved URL when the bookmark
    /// can't be resolved. Sandboxed apps call `startAccessingSecurityScopedResource()`
    /// on the result while they read it.
    public func resolve() -> (url: URL, isStale: Bool) {
        guard let bookmark else { return (url, false) }
        for options: URL.BookmarkResolutionOptions in [[.withSecurityScope, .withoutUI], [.withoutUI]] {
            var isStale = false
            if let resolved = try? URL(resolvingBookmarkData: bookmark, options: options,
                                       relativeTo: nil, bookmarkDataIsStale: &isStale) {
                return (resolved, isStale)
            }
        }
        return (url, false)
    }

    public static func == (lhs: RecentItem, rhs: RecentItem) -> Bool {
        lhs.url.standardizedFileURL == rhs.url.standardizedFileURL
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(url.standardizedFileURL)
    }
}

extension URL {
    /// Runs `body` with access to the file or folder at a security-scoped URL,
    /// and gives the access up when `body` returns or throws.
    ///
    /// Use it on URLs resolved from a security-scoped bookmark, such as
    /// `RecentItem.resolve()`, or handed over by an open panel or a drop. It calls
    /// `startAccessingSecurityScopedResource()` first and, only if that succeeded,
    /// `stopAccessingSecurityScopedResource()` after. A URL that isn't security
    /// scoped, or an app that isn't sandboxed, just runs `body`.
    ///
    /// ```swift
    /// let data = try url.withSecurityScope { try Data(contentsOf: url) }
    /// ```
    ///
    /// `body` is synchronous: the access ends when it returns, so don't start
    /// work in it that reads the file later.
    nonisolated public func withSecurityScope<T>(_ body: () throws -> T) rethrows -> T {
        let accessing = startAccessingSecurityScopedResource()
        defer { if accessing { stopAccessingSecurityScopedResource() } }
        return try body()
    }
}

/// The File › Open Recent list, newest first, kept in user defaults. Each change
/// is mirrored to `NSDocumentController`, which feeds the Dock menu's recent
/// items. Files that no longer exist drop out when the app becomes active.
@Observable public final class RecentItems {
    public private(set) var items: [RecentItem]

    private let key: String
    private let limit: Int
    private let mirrorsToDocumentController: Bool
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var observer: NSObjectProtocol?

    /// - Parameters:
    ///   - key: The user defaults key the list is stored under.
    ///   - mirrorsToDocumentController: Whether to note and clear the same files
    ///     in `NSDocumentController`; off only in tests.
    public init(key: String, limit: Int = 10, defaults: UserDefaults = .standard, mirrorsToDocumentController: Bool = true) {
        self.key = key
        self.limit = limit
        self.mirrorsToDocumentController = mirrorsToDocumentController
        self.defaults = defaults
        let data = defaults.data(forKey: key)
        items = data.flatMap { try? JSONDecoder().decode([RecentItem].self, from: $0) } ?? []
        prune()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.prune() }
        }
    }

    isolated deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    /// Moves `url` to the top of the list.
    public func note(_ url: URL) {
        if mirrorsToDocumentController {
            NSDocumentController.shared.noteNewRecentDocumentURL(url)
        }
        update(Self.adding(RecentItem(url: url), to: items, limit: limit))
    }

    public func remove(_ item: RecentItem) {
        update(items.filter { $0 != item })
    }

    /// Empties the list, here and in `NSDocumentController`.
    public func clear() {
        if mirrorsToDocumentController {
            NSDocumentController.shared.clearRecentDocuments(nil)
        }
        update([])
    }

    /// Follows moved files and drops ones that no longer exist.
    public func prune() {
        let refreshed = items.compactMap { item -> RecentItem? in
            let (resolved, isStale) = item.resolve()
            return resolved.withSecurityScope {
                guard FileManager.default.fileExists(atPath: resolved.path) else { return nil }
                guard isStale || resolved != item.url else { return item }
                // A new bookmark needs the access the old one grants, which is why this is inside the scope.
                let renewed = RecentItem(url: resolved)
                return RecentItem(url: resolved, bookmark: renewed.bookmark ?? item.bookmark)
            }
        }
        update(Self.pruned(refreshed) { _ in true })
    }

    /// The menu title for `item`: its file name, with the folder added where two
    /// recent files share a name.
    public func menuTitle(for item: RecentItem) -> String {
        let titles = Self.menuTitles(for: items.map(\.url))
        return items.firstIndex(of: item).map { titles[$0] } ?? item.url.lastPathComponent
    }

    private func update(_ new: [RecentItem]) {
        guard new.map(\.url) != items.map(\.url) || new.map(\.bookmark) != items.map(\.bookmark) else { return }
        items = new
        defaults.set(try? JSONEncoder().encode(items), forKey: key)
    }

    // MARK: Rules

    /// `item` at the front of `list`, without its older entry, keeping at most `limit`.
    nonisolated public static func adding(_ item: RecentItem, to list: [RecentItem], limit: Int) -> [RecentItem] {
        Array(([item] + list.filter { $0 != item }).prefix(max(limit, 0)))
    }

    /// `list` without items whose file doesn't exist, and without repeats.
    nonisolated public static func pruned(_ list: [RecentItem], exists: (URL) -> Bool) -> [RecentItem] {
        var seen = Set<RecentItem>()
        return list.filter { exists($0.url) && seen.insert($0).inserted }
    }

    /// Menu titles for `urls`, in order. A name two files share gets its parent
    /// folder after an em dash (“Clip.mov — Day 2”), and more of the path when
    /// the folders match too (“Clip.mov — Shoot/Day 2”).
    nonisolated public static func menuTitles(for urls: [URL]) -> [String] {
        let names = urls.map(\.lastPathComponent)
        return urls.indices.map { index in
            let name = names[index]
            let twins = urls.indices.filter { names[$0] == name }
            guard twins.count > 1 else { return name }
            let folders = { (i: Int) in Array(urls[i].deletingLastPathComponent().pathComponents.dropFirst()) }
            let mine = folders(index)
            // The fewest trailing folders that tell this file apart from every twin.
            var depth = 1
            while depth < mine.count,
                  twins.contains(where: { $0 != index && folders($0).suffix(depth) == mine.suffix(depth) }) {
                depth += 1
            }
            let suffix = mine.suffix(depth).joined(separator: "/")
            return suffix.isEmpty ? name : "\(name) — \(suffix)"
        }
    }
}

/// File › Open Recent: the recent files, then Clear Menu. No icons, as on every
/// family menu. `open` gets the resolved URL; a file that has gone since the
/// list was last pruned is removed and beeps instead.
///
/// ```swift
/// CommandGroup(after: .newItem) {
///     Button("Open Video…", action: openVideo).keyboardShortcut("o")
///     OpenRecentMenu(recents: recents) { url in open(url) }
/// }
/// ```
public struct OpenRecentMenu: View {
    private let recents: RecentItems
    private let open: (URL) -> Void

    public init(recents: RecentItems, open: @escaping (URL) -> Void) {
        self.recents = recents
        self.open = open
    }

    public var body: some View {
        Menu("Open Recent") {
            let titles = RecentItems.menuTitles(for: recents.items.map(\.url))
            ForEach(Array(recents.items.enumerated()), id: \.element.id) { index, item in
                Button(titles[index]) { choose(item) }
            }
            if !recents.items.isEmpty {
                Divider()
            }
            Button("Clear Menu") { recents.clear() }
                .disabled(recents.items.isEmpty)
        }
    }

    private func choose(_ item: RecentItem) {
        let url = item.resolve().url
        guard url.withSecurityScope({ FileManager.default.fileExists(atPath: url.path) }) else {
            recents.remove(item)
            NSSound.beep()
            return
        }
        open(url)
    }
}

#Preview("Open Recent") {
    OpenRecentMenu(recents: RecentItems(key: "preview.recents")) { _ in }
        .padding()
}
