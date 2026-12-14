// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "SpeedPulse",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "SpeedPulse", targets: ["SpeedPulse"])
    ],
    targets: [
        .executableTarget(
            name: "SpeedPulse",
            path: "Sources/SpeedPulse"
        )
    ]
)
