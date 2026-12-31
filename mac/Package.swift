// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OpenWalkpad",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "DeerRunProtocol", targets: ["DeerRunProtocol"]),
        .library(name: "PadSession", targets: ["PadSession"]),
        .executable(name: "OpenWalkpad", targets: ["OpenWalkpad"]),
    ],
    targets: [
        .target(
            name: "DeerRunProtocol",
            path: "Sources/DeerRunProtocol"
        ),
        .target(
            name: "PadSession",
            dependencies: ["DeerRunProtocol"],
            path: "Sources/PadSession"
        ),
        .executableTarget(
            name: "OpenWalkpad",
            dependencies: ["DeerRunProtocol", "PadSession"],
            path: "Sources/OpenWalkpad",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "DeerRunProtocolTests",
            dependencies: ["DeerRunProtocol"],
            path: "Tests/DeerRunProtocolTests"
        ),
        .testTarget(
            name: "PadSessionTests",
            dependencies: ["PadSession", "DeerRunProtocol"],
            path: "Tests/PadSessionTests"
        ),
    ]
)
