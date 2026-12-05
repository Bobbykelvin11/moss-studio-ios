// swift-tools-version:5.9
// Lets CI (and Linux) run the pure-Swift unit tests with `swift test`.
// The iOS app itself is built by XcodeGen + xcodebuild.
import PackageDescription

let package = Package(
    name: "MossCore",
    platforms: [.macOS(.v13), .iOS(.v16)],
    targets: [
        .target(name: "MossCore", path: "Shared/Core"),
        .testTarget(name: "MossCoreTests", dependencies: ["MossCore"], path: "Tests/MossCoreTests"),
    ]
)
