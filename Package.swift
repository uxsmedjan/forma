// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Forma",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Forma"),
        .testTarget(name: "FormaTests", dependencies: ["Forma"])
    ]
)
