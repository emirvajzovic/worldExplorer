// swift-tools-version: 6.0
import PackageDescription

// Builds in the Swift 6 language mode with strict concurrency: the whole
// navigation surface is @MainActor.
let package = Package(
    name: "Coordinator",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "Coordinator", targets: ["Coordinator"]),
    ],
    targets: [
        .target(name: "Coordinator"),
        .testTarget(name: "CoordinatorTests", dependencies: ["Coordinator"]),
    ]
)
