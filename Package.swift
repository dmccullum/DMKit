// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DMKit",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "DMKit", targets: ["DMKit"])
    ],
    targets: [
        .target(
            name: "DMKit",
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
