// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "OpenSkydive",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "OpenSkydive", targets: ["OpenSkydive"])
    ],
    targets: [
        .target(
            name: "OpenSkydiveCore",
            path: "Sources/OpenSkydiveCore"
        ),
        .executableTarget(
            name: "OpenSkydive",
            dependencies: ["OpenSkydiveCore"],
            path: "Sources/OpenSkydive"
        ),
        .testTarget(
            name: "OpenSkydiveCoreTests",
            dependencies: ["OpenSkydiveCore"],
            path: "Tests/OpenSkydiveCoreTests"
        )
    ]
)
