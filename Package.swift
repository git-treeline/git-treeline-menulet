// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GitTreelineMenulet",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "GitTreelineMenulet",
            path: "Sources"
        ),
        .testTarget(
            name: "GitTreelineMenuletTests",
            dependencies: ["GitTreelineMenulet"],
            path: "Tests"
        )
    ]
)
