// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DMKit",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "DMKit", targets: ["DMKit"]),
        // Sparkle updates for the Developer ID builds. App Store builds link DMKit only.
        .library(name: "DMUpdates", targets: ["DMUpdates"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1")
    ],
    targets: [
        .target(
            name: "DMKit",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .target(
            name: "DMUpdates",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "DMKitTests",
            dependencies: ["DMKit"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        )
    ],
    swiftLanguageModes: [.v6]
)
