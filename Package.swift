// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Shadowstudio",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "Shadowstudio", targets: ["Shadowstudio"])],
    targets: [
        .target(name: "WireFeedTransport", linkerSettings: [.linkedLibrary("curl")]),
        .target(name: "WireShadows", dependencies: ["WireFeedTransport"],
                swiftSettings: [.swiftLanguageMode(.v5)], linkerSettings: [.linkedLibrary("sqlite3")]),
        .target(name: "SnapShadows"),
        .target(name: "ClipShadows"),
        .target(name: "VoiceShadows"),
        .target(name: "StreamShadows"),
        .target(name: "VideoShadowsCore"),
        .target(name: "VideoShadowsUI", dependencies: ["VideoShadowsCore"]),
        .target(name: "VideoShadows", dependencies: ["VideoShadowsUI"]),
        .executableTarget(name: "Shadowstudio", dependencies: ["WireShadows", "SnapShadows", "ClipShadows",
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
