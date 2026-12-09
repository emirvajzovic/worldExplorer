// swift-tools-version: 6.0
import PackageDescription

// The Logger module builds in the Swift 6 language mode with strict concurrency.
// The mocks and tests stay on the Swift 5 mode because the mocks are
// non-Sendable spies.
let swift5 = [SwiftSetting.swiftLanguageMode(.v5)]

let package = Package(
    name: "Logger",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "Logger",
            targets: ["Logger"]
        ),
        .library(
            name: "LoggerMocks",
            targets: ["LoggerMocks"]
        ),
    ],
    targets: [
        .target(
            name: "Logger",
            path: "Source"
        ),
        .target(
            name: "LoggerMocks",
            dependencies: ["Logger"],
            path: "Tests/Mocks",
            swiftSettings: swift5
        ),
        .testTarget(
            name: "LoggerTests",
            dependencies: ["Logger", "LoggerMocks"],
            path: "Tests/LoggerTests",
            swiftSettings: swift5
        ),
    ]
)
