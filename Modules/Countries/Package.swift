// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Countries",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(name: "CountriesDomain", targets: ["CountriesDomain"]),
        .library(name: "CountriesData", targets: ["CountriesData"]),
        .library(name: "CountriesUI", targets: ["CountriesUI"]),
        .library(name: "CountriesDI", targets: ["CountriesDI"]),
        .library(name: "Countries", targets: ["CountriesDomain", "CountriesData", "CountriesUI", "CountriesDI"]),
    ],
    dependencies: [
        .package(path: "../../Packages/DI"),
    ],
    targets: [
        // MARK: - Sources

        .target(
            name: "CountriesDomain",
            path: "Sources/Domain"
        ),
        .target(
            name: "CountriesData",
            dependencies: [
                "CountriesDomain",
            ],
            path: "Sources/Data"
        ),
        .target(
            name: "CountriesUI",
            dependencies: [
                "CountriesDomain",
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
                .product(name: "DI", package: "DI"),
            ],
            path: "Sources/DI"
        ),

        // MARK: - Tests

        .target(
            name: "CountriesTestSupport",
            dependencies: [
                "CountriesDomain",
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "CountriesDomainTests",
            dependencies: [
                "CountriesDomain",
                "CountriesTestSupport",
            ],
            path: "Tests/Domain"
        ),
        .testTarget(
            name: "CountriesDataTests",
            dependencies: [
                "CountriesData",
                "CountriesDomain",
                "CountriesTestSupport",
            ],
            path: "Tests/Data"
        ),
        .testTarget(
            name: "CountriesUITests",
            dependencies: [
                "CountriesUI",
                "CountriesDomain",
                "CountriesTestSupport",
            ],
            path: "Tests/UI"
        ),
        .testTarget(
            name: "CountriesDITests",
            dependencies: [
                "CountriesDI",
                "CountriesDomain",
                .product(name: "DI", package: "DI"),
                .product(name: "DITestSupport", package: "DI"),
            ],
            path: "Tests/DI"
        ),
    ]
)
