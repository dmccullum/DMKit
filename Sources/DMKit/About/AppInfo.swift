import Foundation

/// The app's name, version and copyright as its Info.plist states them.
nonisolated public struct AppInfo: Equatable, Sendable {
    /// The first of these that's present and not blank: `CFBundleDisplayName`
    /// (localized, then as written), `CFBundleName` (localized, then as written),
    /// the `.app` folder's name, and last the process name. An unbundled
    /// `swift run` build has no Info.plist, so it gets the executable's name,
    /// such as “TallyApp”; pass the name the app should show with `named(_:)` or
    /// the `appName:` parameter of `AboutScene`, `AboutCommands` and
    /// `FamilyHelpCommands`.
    public var name: String
    /// `CFBundleShortVersionString`.
    public var version: String?
    /// `CFBundleVersion`.
    public var build: String?
    /// `NSHumanReadableCopyright`, such as “Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0.”
    public var copyright: String?

    public init(name: String, version: String? = nil, build: String? = nil, copyright: String? = nil) {
        self.name = name
        self.version = version
        self.build = build
        self.copyright = copyright
    }

    /// Reads an Info.plist dictionary. Blank values count as missing.
    ///
    /// - Parameters:
    ///   - localizedInfoDictionary: The bundle's `InfoPlist.strings` values, which
    ///     win over `infoDictionary` for the name.
    ///   - bundlePath: The bundle's folder; when it ends in `.app`, its name is
    ///     used if the plist has none.
    ///   - fallbackName: The name when nothing else gives one.
    public init(
        infoDictionary info: [String: Any],
        localizedInfoDictionary localized: [String: Any] = [:],
        bundlePath: String? = nil,
        fallbackName: String = ProcessInfo.processInfo.processName
    ) {
        func string(_ key: String, in dictionary: [String: Any]) -> String? {
            Self.nonBlank(dictionary[key] as? String)
        }
        func string(_ key: String) -> String? {
            string(key, in: info)
        }
        let name = string("CFBundleDisplayName", in: localized)
            ?? string("CFBundleDisplayName")
            ?? string("CFBundleName", in: localized)
            ?? string("CFBundleName")
            ?? Self.appFolderName(bundlePath)
            ?? fallbackName
        self.init(
            name: name,
            version: string("CFBundleShortVersionString"),
            build: string("CFBundleVersion"),
            copyright: string("NSHumanReadableCopyright")
        )
    }

    public init(bundle: Bundle) {
        self.init(infoDictionary: bundle.infoDictionary ?? [:],
                  localizedInfoDictionary: bundle.localizedInfoDictionary ?? [:],
                  bundlePath: bundle.bundlePath)
    }

    /// The running app.
    public static var main: AppInfo { AppInfo(bundle: .main) }

    /// The same info under another name, or unchanged when `name` is nil or blank.
    ///
    /// ```swift
    /// AboutScene(info: AppInfo.main.named("Tally")) { CardLanding() }
    /// ```
    public func named(_ name: String?) -> AppInfo {
        guard let name = Self.nonBlank(name) else { return self }
        var info = self
        info.name = name
        return info
    }

    /// “Tally” for “/Applications/Tally.app”; nil for a folder that isn't an app bundle.
    static func appFolderName(_ bundlePath: String?) -> String? {
        guard let bundlePath else { return nil }
        let url = URL(fileURLWithPath: bundlePath)
        guard url.pathExtension.lowercased() == "app" else { return nil }
        return nonBlank(url.deletingPathExtension().lastPathComponent)
    }

    private static func nonBlank(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// The copyright split after each sentence, so “Copyright © 2026 Daniel
    /// McCullum. Licensed under GPL-3.0.” becomes “Copyright © 2026 Daniel
    /// McCullum.” and “Licensed under GPL-3.0.”. A single sentence stays one
    /// line; no copyright gives no lines.
    public var copyrightLines: [String] {
        guard let copyright else { return [] }
        let sentences = copyright.components(separatedBy: ". ")
        return sentences.enumerated().compactMap { index, sentence in
            let line = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { return nil }
            return index < sentences.count - 1 ? line + "." : line
        }
    }

    /// “Version 1.2 (34)”, “Version 1.2” when the build matches or is missing,
    /// or nil when there's no version at all.
    public var versionLine: String? {
        switch (version, build) {
        case let (version?, build?) where build != version: "Version \(version) (\(build))"
        case let (version?, _): "Version \(version)"
        case let (nil, build?): "Build \(build)"
        case (nil, nil): nil
        }
    }
}
