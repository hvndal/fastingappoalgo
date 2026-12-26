// swift-tools-version:5.9
// Builds only the pure logic in Shared/Core so it can be tested without Xcode.
import PackageDescription

let package = Package(
    name: "EmberCore",
    targets: [
        .target(name: "EmberCore", path: "Shared/Core"),
        .testTarget(name: "CoreTests", dependencies: ["EmberCore"], path: "Tests/CoreTests"),
    ]
)
