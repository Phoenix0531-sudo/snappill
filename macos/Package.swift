// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SnapPillMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SnapPillCore", targets: ["SnapPillCore"]),
        .executable(name: "SnapPillMac", targets: ["SnapPillMac"])
    ],
    targets: [
        .target(
            name: "SnapPillCore",
            path: "Sources/SnapPillCore"
        ),
        .executableTarget(
            name: "SnapPillMac",
            dependencies: ["SnapPillCore"],
            path: "Sources/SnapPillMac"
        ),
        .testTarget(
            name: "SnapPillCoreTests",
            dependencies: ["SnapPillCore"],
            path: "Tests/SnapPillCoreTests"
        )
    ]
)
