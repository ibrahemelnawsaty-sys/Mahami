// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Mahami",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // An xtool project should contain exactly one library product,
        // representing the main app.
        .library(
            name: "Mahami",
            targets: ["Mahami"]
        ),
    ],
    dependencies: [
        .package(path: "Packages/MahamiCore"),
    ],
    targets: [
        .target(
            name: "Mahami",
            dependencies: [
                .product(name: "MahamiCore", package: "MahamiCore"),
            ],
            resources: [
                .process("Resources"),
            ]
        ),
    ],
    swiftLanguageModes: [.v5]
)
