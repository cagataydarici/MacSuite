// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MacSuite",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "MacSuiteCore", targets: ["MacSuiteCore"]),
        .executable(name: "temizmac", targets: ["temizmac"]),
        .executable(name: "MacSuiteApp", targets: ["MacSuiteApp"])
    ],
    targets: [
        .target(name: "MacSuiteCore"),
        .executableTarget(name: "temizmac", dependencies: ["MacSuiteCore"]),
        .executableTarget(name: "MacSuiteApp", dependencies: ["MacSuiteCore"]),
        .testTarget(name: "MacSuiteCoreTests", dependencies: ["MacSuiteCore"])
    ]
)
