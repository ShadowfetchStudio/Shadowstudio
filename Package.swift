// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Shadowstudio",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "Shadowstudio", targets: ["Shadowstudio"])],
    targets: [
        .target(name: "StudioKit"),
        .testTarget(name: "StudioKitTests", dependencies: ["StudioKit"]),
        .target(name: "WireFeedTransport", linkerSettings: [.linkedLibrary("curl")]),
        .target(name: "WireShadows", dependencies: ["StudioKit", "WireFeedTransport"],
                swiftSettings: [.swiftLanguageMode(.v5)], linkerSettings: [.linkedLibrary("sqlite3")]),
        .target(name: "SnapShadows", dependencies: ["StudioKit"]),
        .target(name: "ClipShadows", dependencies: ["StudioKit"]),
        .target(name: "VoiceShadows", dependencies: ["StudioKit"]),
        .target(name: "StreamShadows", dependencies: ["StudioKit"]),
        .target(name: "VideoShadowsCore"),
        .target(name: "VideoShadowsUI", dependencies: ["StudioKit", "VideoShadowsCore"]),
        .target(name: "VideoShadows", dependencies: ["VideoShadowsUI"]),
        .executableTarget(name: "Shadowstudio", dependencies: ["StudioKit", "WireShadows", "SnapShadows", "ClipShadows",
                            "VoiceShadows", "StreamShadows", "VideoShadows", "VideoShadowsUI"]),
        .testTarget(name: "ShadowstudioTests", dependencies: ["Shadowstudio", "WireShadows", "SnapShadows",
                    "ClipShadows", "VoiceShadows", "StreamShadows", "VideoShadows", "VideoShadowsUI"]),
        .testTarget(name: "WireShadowsTests", dependencies: ["WireShadows"]),
        .testTarget(name: "ClipShadowsTests", dependencies: ["ClipShadows"]),
        .testTarget(name: "SnapShadowsTests", dependencies: ["SnapShadows"]),
        .testTarget(name: "VoiceShadowsTests", dependencies: ["VoiceShadows"], exclude: ["fixtures"]),
        .testTarget(name: "StreamShadowsTests", dependencies: ["StreamShadows"]),
        .testTarget(name: "VideoShadowsCoreTests", dependencies: ["VideoShadowsCore"], exclude: ["Fixtures"]),
        .testTarget(name: "VideoShadowsUITests", dependencies: ["VideoShadowsUI"])
    ]
)
