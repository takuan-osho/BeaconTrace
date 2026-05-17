// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BeaconTrace",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "BeaconTraceCore", targets: ["BeaconTraceCore"]),
        .executable(name: "BeaconTrace", targets: ["BeaconTrace"])
    ],
    targets: [
        .target(
            name: "BeaconTraceCore",
            path: "Sources/BeaconTraceCore",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .executableTarget(
            name: "BeaconTrace",
            dependencies: ["BeaconTraceCore"],
            path: "Sources/BeaconTrace",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "BeaconTraceTests",
            dependencies: ["BeaconTraceCore", "BeaconTrace"],
            path: "Tests/BeaconTraceTests"
        )
    ]
)
