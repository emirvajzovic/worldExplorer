// swift-tools-version: 6.0
import PackageDescription

// Builds in the Swift 6 language mode with strict concurrency — the provider
// surface is Sendable and the token interceptor is an actor.
let package = Package(
    name: "Networking",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(
            name: "Networking",
            targets: ["Networking"]
        ),
        // Test-only spies — link from test targets, never from the app.
        .library(
            name: "NetworkingMocks",
            targets: ["NetworkingMocks"]
        ),
    ],
    targets: [
        .target(
            name: "Networking",
            path: "Source"
        ),
        .target(
            name: "NetworkingMocks",
            dependencies: ["Networking"],
            path: "Tests/Mocks"
        ),
        .testTarget(
            name: "NetworkingTests",
            dependencies: ["Networking", "NetworkingMocks"],
            path: "Tests/NetworkingTests"
        ),
    ]
)
