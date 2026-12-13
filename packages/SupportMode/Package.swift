// swift-tools-version:5.5

import PackageDescription

let package = Package(
    name: "SupportMode",
    platforms: [.macOS(.v10_13)],
    products: [
        .library(name: "SupportMode", targets: ["SupportMode"]),
    ],
    dependencies: [
        .package(name: "SharedCore", path: "../SharedCore"),
    ],
    targets: [
        .target(
            name: "SupportMode",
            dependencies: [
                .product(name: "SharedCore", package: "SharedCore", condition: nil),
            ],
            path: "Sources/SupportMode"),
        .testTarget(
            name: "SupportModeTests",
            dependencies: [
                "SupportMode",
                .product(name: "SharedCore", package: "SharedCore", condition: nil),
            ],
            path: "Tests/SupportModeTests"),
    ]
)
