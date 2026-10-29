import Foundation
import Testing
@testable import DMKit

@Suite("AppInfo")
struct AppInfoTests {
    @Test func readsInfoPlistFields() {
        let info = AppInfo(infoDictionary: [
            "CFBundleName": "Pluck",
            "CFBundleShortVersionString": "1.2",
            "CFBundleVersion": "34",
            "NSHumanReadableCopyright": "Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0."
        ])
        #expect(info.name == "Pluck")
        #expect(info.versionLine == "Version 1.2 (34)")
        #expect(info.copyright == "Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0.")
    }

    @Test func prefersDisplayName() {
        let info = AppInfo(infoDictionary: ["CFBundleDisplayName": "Tally", "CFBundleName": "TallyApp"])
        #expect(info.name == "Tally")
    }

    @Test func treatsBlankValuesAsMissing() {
        let info = AppInfo(infoDictionary: [
            "CFBundleDisplayName": "  ",
            "CFBundleName": "Squish",
            "CFBundleShortVersionString": "",
            "NSHumanReadableCopyright": " \n"
        ], fallbackName: "Fallback")
        #expect(info.name == "Squish")
        #expect(info.version == nil)
        #expect(info.copyright == nil)
    }

    @Test func prefersLocalizedNames() {
        let info = AppInfo(infoDictionary: ["CFBundleDisplayName": "Tally", "CFBundleName": "TallyApp"],
                           localizedInfoDictionary: ["CFBundleDisplayName": "Tally Pro"])
        #expect(info.name == "Tally Pro")
        let named = AppInfo(infoDictionary: ["CFBundleName": "TallyApp"], localizedInfoDictionary: ["CFBundleName": "Tally"])
        #expect(named.name == "Tally")
    }

    @Test func fallsBackToTheAppFolderName() {
        let info = AppInfo(infoDictionary: [:], bundlePath: "/Applications/Tally.app", fallbackName: "TallyApp")
        #expect(info.name == "Tally")
    }

    @Test func ignoresFoldersThatArentApps() {
        let info = AppInfo(infoDictionary: [:], bundlePath: "/Users/me/Tally/.build/out/Products/Debug", fallbackName: "TallyApp")
        #expect(info.name == "TallyApp")
        #expect(AppInfo.appFolderName("/Applications/.app") == nil)
    }

    @Test func plistNamesWinOverTheFolderName() {
        let info = AppInfo(infoDictionary: ["CFBundleName": "Squish"], bundlePath: "/Applications/Squish 2.app")
        #expect(info.name == "Squish")
    }

    @Test func namedReplacesOnlyWithARealName() {
        let info = AppInfo(name: "TallyApp", version: "1.0")
        #expect(info.named("Tally") == AppInfo(name: "Tally", version: "1.0"))
        #expect(info.named(nil) == info)
        #expect(info.named("  ") == info)
    }

    @Test func fallsBackToProcessName() {
        #expect(AppInfo(infoDictionary: [:], fallbackName: "Undertone").name == "Undertone")
    }

    @Test func ignoresNonStringValues() {
        let info = AppInfo(infoDictionary: ["CFBundleName": 7, "CFBundleVersion": ["3"]], fallbackName: "Ditto")
        #expect(info.name == "Ditto")
        #expect(info.build == nil)
    }

    @Test(arguments: [
        ("1.2", "34", "Version 1.2 (34)"),
        ("1.2", "1.2", "Version 1.2"),
        ("1.2", nil, "Version 1.2"),
        (nil, "34", "Build 34")
    ] as [(String?, String?, String)])
    func versionLine(version: String?, build: String?, expected: String) {
        #expect(AppInfo(name: "App", version: version, build: build).versionLine == expected)
    }

    @Test func noVersionLineWithoutVersionOrBuild() {
        #expect(AppInfo(name: "App").versionLine == nil)
    }

    @Test(arguments: [
        ("Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0.",
         ["Copyright © 2026 Daniel McCullum.", "Licensed under GPL-3.0."]),
        ("Copyright © 2026 Daniel McCullum.", ["Copyright © 2026 Daniel McCullum."]),
        ("Copyright © 2026 Daniel McCullum", ["Copyright © 2026 Daniel McCullum"]),
        ("Licensed under GPL-3.0.  All rights reserved.", ["Licensed under GPL-3.0.", "All rights reserved."])
    ] as [(String, [String])])
    func copyrightSplitsAtSentences(copyright: String, expected: [String]) {
        #expect(AppInfo(name: "App", copyright: copyright).copyrightLines == expected)
    }

    @Test func noCopyrightLinesWithoutCopyright() {
        #expect(AppInfo(name: "App").copyrightLines.isEmpty)
    }

    @Test func aboutLinksSkipMissingURLs() {
        let links = AboutLinks(website: URL(string: "https://example.com"), acknowledgements: URL(fileURLWithPath: "/tmp/n.txt"))
        #expect(links.items.map(\.title) == ["Website", "Acknowledgements"])
        #expect(AboutLinks().items.isEmpty)
    }
}
