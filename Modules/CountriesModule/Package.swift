// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CountriesModule",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "CountriesDomain", targets: ["CountriesDomain"]),
        .library(name: "CountriesData", targets: ["CountriesData"]),
        .library(name: "CountriesUI", targets: ["CountriesUI"]),
        .library(name: "CountriesDI", targets: ["CountriesDI"]),
        .library(name: "CountriesModule", targets: ["CountriesDomain", "CountriesData", "CountriesUI", "CountriesDI"]),
    ],
    dependencies: [
        .package(path: "../../Packages/Cache"),
        .package(path: "../../Packages/Coordinator"),
        .package(path: "../../Packages/Database"),
        .package(path: "../../Packages/DI"),
        .package(path: "../../Packages/Logger"),
        .package(path: "../../Packages/MVVM"),
        .package(path: "../../Packages/Networking"),
        .package(path: "../../Packages/RemoteImage"),
        .package(path: "../../Packages/StyleGuide"),
    ],
    targets: [
        // MARK: - Sources

        .target(
            name: "CountriesDomain",
            dependencies: [
                .product(name: "DI", package: "DI"),
                .product(name: "Logger", package: "Logger"),
            ],
            path: "Sources/Domain"
        ),
        .target(
            name: "CountriesData",
            dependencies: [
                "CountriesDomain",
                .product(name: "Cache", package: "Cache"),
                .product(name: "Database", package: "Database"),
                .product(name: "DI", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "Networking", package: "Networking"),
            ],
            path: "Sources/Data"
        ),
        .target(
            name: "CountriesUI",
            dependencies: [
                "CountriesDomain",
                .product(name: "Coordinator", package: "Coordinator"),
                .product(name: "DI", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "MVVM", package: "MVVM"),
                .product(name: "RemoteImage", package: "RemoteImage"),
                .product(name: "StyleGuide", package: "StyleGuide"),
            ],
            path: "Sources/UI",
            resources: [
                .process("Resources"),
            ]
        ),
        .target(
            name: "CountriesDI",
            dependencies: [
                "CountriesDomain",
                "CountriesData",
                .product(name: "Cache", package: "Cache"),
                .product(name: "Database", package: "Database"),
                .product(name: "DI", package: "DI"),
            ],
            path: "Sources/DI"
        ),

        // MARK: - Tests

        .target(
            name: "CountriesTestSupport",
            dependencies: [
                "CountriesDomain",
                .product(name: "DI", package: "DI"),
                .product(name: "Logger", package: "Logger"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "CountriesDomainTests",
            dependencies: [
                "CountriesDomain",
                "CountriesTestSupport",
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
            ],
            path: "Tests/Domain"
        ),
        .testTarget(
            name: "CountriesDataTests",
            dependencies: [
                "CountriesData",
                "CountriesDomain",
                "CountriesTestSupport",
                .product(name: "Cache", package: "Cache"),
                .product(name: "Database", package: "Database"),
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
                .product(name: "Networking", package: "Networking"),
            ],
            path: "Tests/Data"
        ),
        .testTarget(
            name: "CountriesUITests",
            dependencies: [
                "CountriesUI",
                "CountriesDomain",
                "CountriesTestSupport",
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "StyleGuide", package: "StyleGuide"),
            ],
            path: "Tests/UI"
        ),
        .testTarget(
            name: "CountriesDITests",
            dependencies: [
                "CountriesDI",
                "CountriesData",
                "CountriesDomain",
                .product(name: "Cache", package: "Cache"),
                .product(name: "Database", package: "Database"),
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "Networking", package: "Networking"),
            ],
            path: "Tests/DI"
        ),
    ]
)
