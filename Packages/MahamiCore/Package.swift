// swift-tools-version: 6.0

import PackageDescription

// Platform-independent app logic: models, persistence and view models.
// It imports only Foundation and Observation, so `swift test` runs on
// Linux, Windows and macOS without an Apple SDK.
let package = Package(
    name: "MahamiCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "MahamiCore",
            targets: ["MahamiCore"]
        ),
    ],
    targets: [
        .target(
            name: "MahamiCore"
        ),
        .testTarget(
            name: "MahamiCoreTests",
            dependencies: ["MahamiCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
