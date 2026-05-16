// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BeaconTrace",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "BeaconTrace", targets: ["BeaconTrace"])
    ],
    targets: [
        .executableTarget(
            name: "BeaconTrace",
            path: "Sources/BeaconTrace",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "BeaconTraceTests",
            dependencies: ["BeaconTrace"],
            path: "Tests/BeaconTraceTests"
        )
    ]
)
