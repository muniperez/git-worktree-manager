// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "WorktreeManager",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "WorktreeManager", targets: ["WorktreeManager"])
    ],
    targets: [
        .executableTarget(
            name: "WorktreeManager",
            path: "Sources/WorktreeManager"
        )
    ]
)
