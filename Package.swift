// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "NotchPocket",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "NotchPocketCore", targets: ["NotchPocketCore"]),
        .executable(name: "NotchPocket", targets: ["NotchPocket"])
    ],
    targets: [
        .target(
            name: "NotchPocketCore",
            dependencies: [],
            path: "Sources/NotchPocketCore"
        ),
        .executableTarget(
            name: "NotchPocket",
            dependencies: ["NotchPocketCore"],
            path: "Sources/NotchPocket"
        ),
        .testTarget(
            name: "NotchPocketCoreTests",
            dependencies: ["NotchPocketCore"],
            path: "Tests/NotchPocketCoreTests"
        )
    ]
)
