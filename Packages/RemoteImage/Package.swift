// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RemoteImage",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "RemoteImage", targets: ["RemoteImage"]),
    ],
    dependencies: [
        .package(path: "../Cache"),
    ],
    targets: [
        .target(
            name: "RemoteImage",
            dependencies: [
                .product(name: "Cache", package: "Cache"),
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "RemoteImageTests",
            dependencies: ["RemoteImage"],
            path: "Tests/RemoteImageTests"
        ),
    ]
)
