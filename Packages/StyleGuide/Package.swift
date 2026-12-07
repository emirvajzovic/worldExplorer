// swift-tools-version: 6.0
import PackageDescription

// The app's design system: tokens (colour, type, spacing, radii, icons) and the
// reusable SwiftUI components built from them. Depends on nothing but the SDK.
let package = Package(
    name: "StyleGuide",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "StyleGuide", targets: ["StyleGuide"]),
    ],
    targets: [
        .target(name: "StyleGuide", resources: [.process("Resources")]),
        .testTarget(name: "StyleGuideTests", dependencies: ["StyleGuide"]),
    ]
)
