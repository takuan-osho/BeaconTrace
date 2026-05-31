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
        .library(name: "BeaconTraceFeature", targets: ["BeaconTraceFeature"]),
        .executable(name: "BeaconTraceSwiftPM", targets: ["BeaconTraceSwiftPM"])
    ],
    targets: [
        .target(
            name: "BeaconTraceCore",
            path: "Sources/BeaconTraceCore",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .target(
            name: "BeaconTraceFeature",
            dependencies: ["BeaconTraceCore"],
            path: "Sources/BeaconTraceFeature",
            exclude: [
                "Resources/Localizable.xcstrings"
            ],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .executableTarget(
            name: "BeaconTraceSwiftPM",
            dependencies: ["BeaconTraceFeature"],
            path: "Sources/BeaconTrace",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "BeaconTraceTests",
            dependencies: ["BeaconTraceCore", "BeaconTraceFeature"],
            path: "Tests/BeaconTraceTests"
        )
    ]
)
