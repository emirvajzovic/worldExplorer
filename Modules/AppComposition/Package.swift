// swift-tools-version: 6.0
import PackageDescription

/// What the app puts together before its first screen: its configuration,
/// the shared objects and each feature's registration, and the root of
/// navigation. The app target only calls into it, so no test is hosted there.
let package = Package(
    name: "AppComposition",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "AppComposition", targets: ["AppComposition"]),
    ],
    dependencies: [
        .package(path: "../CountriesModule"),
        .package(path: "../../Packages/Coordinator"),
        .package(path: "../../Packages/DI"),
        .package(path: "../../Packages/Logger"),
        .package(path: "../../Packages/Networking"),
        .package(path: "../../Packages/StyleGuide"),
    ],
    targets: [
        .target(
            name: "AppComposition",
            dependencies: [
                .product(name: "CountriesDI", package: "CountriesModule"),
                .product(name: "CountriesUI", package: "CountriesModule"),
                .product(name: "Coordinator", package: "Coordinator"),
                .product(name: "DI", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "Networking", package: "Networking"),
                .product(name: "StyleGuide", package: "StyleGuide"),
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "AppCompositionTests",
            dependencies: [
                "AppComposition",
                .product(name: "CountriesDomain", package: "CountriesModule"),
                .product(name: "CountriesUI", package: "CountriesModule"),
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "Networking", package: "Networking"),
            ],
            path: "Tests"
        ),
    ]
)
