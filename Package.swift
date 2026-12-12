// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Rutform",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Rutform"),
        .testTarget(name: "RutformTests", dependencies: ["Rutform"])
    ]
)
