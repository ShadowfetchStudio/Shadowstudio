// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Shadowstudio",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "Shadowstudio", targets: ["Shadowstudio"])],
    targets: [
        .target(name: "StudioTestSupport", path: "Tests/StudioTestSupport"),
        .target(name: "StudioKit"),
        .testTarget(name: "StudioKitTests", dependencies: ["StudioTestSupport", "StudioKit"]),
        .target(name: "WireFeedTransport", linkerSettings: [.linkedLibrary("curl")]),
        .target(name: "WireShadows", dependencies: ["StudioKit", "WireFeedTransport"],
                swiftSettings: [.swiftLanguageMode(.v5)], linkerSettings: [.linkedLibrary("sqlite3")]),
        .target(name: "SnapShadows", dependencies: ["StudioKit"]),
        .target(name: "ClipShadows", dependencies: ["StudioKit"], resources: [.copy("TitleBackground.mov")]),
        .target(name: "VoiceShadows", dependencies: ["StudioKit"]),
        .target(name: "StreamShadows", dependencies: ["StudioKit"]),
        .target(name: "VideoShadowsCore"),
        .target(name: "VideoShadowsUI", dependencies: ["StudioKit", "VideoShadowsCore"]),
        .target(name: "VideoShadows", dependencies: ["VideoShadowsUI"]),
        .executableTarget(name: "Shadowstudio", dependencies: ["StudioKit", "WireShadows", "SnapShadows", "ClipShadows",
                            "VoiceShadows", "StreamShadows", "VideoShadows", "VideoShadowsUI"]),
        .testTarget(name: "ShadowstudioTests", dependencies: ["Shadowstudio", "WireShadows", "SnapShadows",
                    "ClipShadows", "VoiceShadows", "StreamShadows", "VideoShadows", "VideoShadowsUI"]),
        .testTarget(name: "WireShadowsTests", dependencies: ["StudioTestSupport", "WireShadows"]),
        .testTarget(name: "ClipShadowsTests", dependencies: ["StudioTestSupport", "ClipShadows"]),
        .testTarget(name: "SnapShadowsTests", dependencies: ["StudioTestSupport", "SnapShadows", "StudioKit"]),
        .testTarget(name: "VoiceShadowsTests", dependencies: ["StudioTestSupport", "VoiceShadows"], exclude: ["fixtures"]),
        .testTarget(name: "StreamShadowsTests", dependencies: ["StudioTestSupport", "StreamShadows"]),
        .testTarget(name: "VideoShadowsCoreTests", dependencies: ["StudioTestSupport", "VideoShadowsCore"], exclude: ["Fixtures"]),
        .testTarget(name: "VideoShadowsUITests", dependencies: ["StudioTestSupport", "VideoShadowsUI"])
    ]
)
