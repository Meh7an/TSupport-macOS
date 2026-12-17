// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "SupportTemplatesXPC",
    platforms: [.macOS(.v10_13)],
    products: [
        .library(name: "SupportTemplatesXPC", targets: ["SupportTemplatesXPC"]),
        .library(name: "SupportTemplatesServer", targets: ["SupportTemplatesServer"]),
    ],
    dependencies: [
        .package(name: "SupportTemplates", path: "../../submodules/telegram-ios/submodules/TelegramUI/Components/Support/SupportTemplates"),
    ],
    targets: [
        .target(name: "SupportTemplatesXPC", dependencies: [
            .product(name: "SupportTemplates", package: "SupportTemplates", condition: nil),
        ]),
        .target(name: "SupportTemplatesServer", dependencies: [
            "SupportTemplatesXPC",
            .product(name: "SupportTemplates", package: "SupportTemplates", condition: nil),
        ]),
        .testTarget(name: "SupportTemplatesXPCTests", dependencies: [
            "SupportTemplatesXPC",
            "SupportTemplatesServer",
            .product(name: "SupportTemplates", package: "SupportTemplates", condition: nil),
        ]),
    ]
)
