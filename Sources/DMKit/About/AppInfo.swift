import Foundation

/// The app's name, version and copyright as its Info.plist states them.
nonisolated public struct AppInfo: Equatable, Sendable {
    /// `CFBundleDisplayName`, else `CFBundleName`, else the executable name.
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
    public init(infoDictionary info: [String: Any], fallbackName: String = ProcessInfo.processInfo.processName) {
        func string(_ key: String) -> String? {
            guard let value = info[key] as? String else { return nil }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        self.init(
            name: string("CFBundleDisplayName") ?? string("CFBundleName") ?? fallbackName,
            version: string("CFBundleShortVersionString"),
            build: string("CFBundleVersion"),
            copyright: string("NSHumanReadableCopyright")
        )
    }

    public init(bundle: Bundle) {
        self.init(infoDictionary: bundle.infoDictionary ?? [:])
    }

    /// The running app.
    public static var main: AppInfo { AppInfo(bundle: .main) }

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
