// swift-tools-version: 6.0
import PackageDescription

// Builds in the Swift 6 language mode with strict concurrency — the whole
// public surface is @MainActor.
let package = Package(
    name: "MVVM",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "MVVM", targets: ["MVVM"]),
    ],
    targets: [
        .target(
            name: "MVVM"
        ),
        .testTarget(
            name: "MVVMTests",
            dependencies: ["MVVM"]
        ),
    ]
)
