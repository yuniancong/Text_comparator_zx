// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TextCompator",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "TextCompator", targets: ["TextCompator"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.8.1"),
    ],
    targets: [
        .executableTarget(
            name: "TextCompator",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/TextCompator",
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]),
        .testTarget(
            name: "TextCompatorTests",
            dependencies: ["TextCompator"],
            path: "Tests",
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]),
    ])
