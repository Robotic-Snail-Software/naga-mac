// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NagaKit",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CNagaUSB", linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("CoreFoundation")]),
        .target(name: "NagaKit", dependencies: ["CNagaUSB"]),
        .executableTarget(name: "nagactl", dependencies: ["NagaKit"]),
        .executableTarget(name: "NagaApp", dependencies: ["NagaKit"]),
        .testTarget(name: "NagaKitTests", dependencies: ["NagaKit"]),
    ]
)
