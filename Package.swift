// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TodoNotch",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "TodoCore"),
        .executableTarget(name: "TodoNotch", dependencies: ["TodoCore"]),
        .testTarget(name: "TodoCoreTests", dependencies: ["TodoCore"]),
    ]
)
