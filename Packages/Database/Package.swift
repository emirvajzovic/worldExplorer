// swift-tools-version: 6.0
import PackageDescription

// Builds in the Swift 6 language mode with strict concurrency: the provider is
// actor-isolated and persistent models never leave it.
let package = Package(
    name: "Database",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "Database", targets: ["Database"]),
    ],
    targets: [
        .target(name: "Database", path: "Sources/Database"),
        .testTarget(name: "DatabaseTests", dependencies: ["Database"], path: "Tests/DatabaseTests"),
    ]
)
