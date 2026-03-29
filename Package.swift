// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "aura-tools",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "AuraCore",
            targets: ["AuraCore"]),
    ],
    targets: [
        .target(
            name: "AuraCore",
            path: "Sources/AuraCore"),
        .executableTarget(
            name: "aura-off",
            dependencies: ["AuraCore"],
            path: "Sources/aura-off"),
        .executableTarget(
            name: "aura-on",
            dependencies: ["AuraCore"],
            path: "Sources/aura-on"),
        .executableTarget(
            name: "AuraControl",
            dependencies: ["AuraCore"],
            path: "Sources/AuraControl"),
    ]
)
