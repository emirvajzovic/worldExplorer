// swift-tools-version: 6.0
import PackageDescription

// Builds in the Swift 6 language mode with strict concurrency: the cache is
// actor-isolated and its public surface is Sendable.
let package = Package(
    name: "Cache",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "Cache", targets: ["Cache"]),
        // Test-only spies. Link from test targets, never from the app.
        .library(name: "CacheMocks", targets: ["CacheMocks"]),
    ],
    targets: [
        .target(name: "Cache", path: "Sources/Cache"),
        .target(name: "CacheMocks", dependencies: ["Cache"], path: "Tests/Mocks"),
        .testTarget(name: "CacheTests", dependencies: ["Cache", "CacheMocks"], path: "Tests/CacheTests"),
    ]
)
