// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DI",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "DI",
            targets: ["DI"]
        ),
        .library(
            name: "DITestSupport",
            targets: ["DITestSupport"]
        ),
    ],
    targets: [
        .target(
            name: "DI",
            path: "Source"
        ),
        .target(
            name: "DITestSupport",
            dependencies: ["DI"],
            path: "TestSupport"
        ),
        .testTarget(
            name: "DITests",
            dependencies: ["DI", "DITestSupport"],
            path: "Tests"
        ),
    ]
)
