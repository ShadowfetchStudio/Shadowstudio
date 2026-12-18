import Foundation

/// A live destination StreamShadows knows how to configure natively.
///
/// Raw values are persisted (UserDefaults keys and Keychain accounts), so they must never change.
/// Ingest servers and limits follow each service's published encoder guidance and the OBS Studio
/// `rtmp-services` catalog. Services that hand out a per-account or per-event server leave
/// `defaultIngestURL` empty so the user pastes the exact URL their dashboard shows.
public enum StreamingPlatform: String, CaseIterable, Identifiable, Codable, Sendable {
    case youtube = "youtube"
    case twitch = "twitch"
    case x = "x"
    case kick = "kick"
    case facebook = "facebook"
    case instagram = "instagram"
    case tiktok = "tiktok"
    case linkedin = "linkedin"
    case rumble = "rumble"
    case steam = "steam"
    case vimeo = "vimeo"
    case restream = "restream"
    case soop = "soop"
    case chzzk = "chzzk"
    case bilibili = "bilibili"
    case picarto = "picarto"
    case custom = "custom"

    public var id: String { rawValue }

    /// Destinations shown before the user adds any others (the pre-2.5 set).
    public static let defaultVisible: [StreamingPlatform] = [.youtube, .twitch, .x, .custom]

    public enum Category: String, CaseIterable, Identifiable, Sendable {
        case social, gaming, video
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .social: "Social & Creator"
            case .gaming: "Gaming"
            case .video: "Video & Restreaming"
            }
        }
    }

    public var category: Category {
        switch self {
        case .youtube, .x, .facebook, .instagram, .tiktok, .linkedin, .rumble: .social
        case .twitch, .kick, .steam, .soop, .chzzk, .bilibili, .picarto: .gaming
        case .vimeo, .restream, .custom: .video
        }
    }

    private var branding: (displayName: String, monogram: String, accentHex: String, dashboard: String?) {
        switch self {
        case .youtube: ("YouTube", "YT", "#FF0033", "https://studio.youtube.com")
        case .twitch: ("Twitch", "TW", "#9146FF", "https://dashboard.twitch.tv/settings/stream")
        case .x: ("X (Twitter)", "X", "#1D9BF0", "https://studio.x.com/producer")
        case .kick: ("Kick", "K", "#53FC18", "https://kick.com/dashboard/settings/stream")
        case .facebook: ("Facebook Live", "f", "#0866FF", "https://www.facebook.com/live/producer")
        case .instagram: ("Instagram Live", "IG", "#E1306C", "https://www.instagram.com")
        case .tiktok: ("TikTok LIVE", "TT", "#FE2C55", "https://www.tiktok.com")
        case .linkedin: ("LinkedIn Live", "in", "#0A66C2", "https://www.linkedin.com")
        case .rumble: ("Rumble", "R", "#85C742", "https://rumble.com/account/live-streaming")
        case .steam: ("Steam Broadcasting", "ST", "#66C0F4", "https://steamcommunity.com/broadcast/rtmp")
        case .vimeo: ("Vimeo", "V", "#17D5FF", "https://vimeo.com/manage/events")
        case .restream: ("Restream", "RS", "#FF5F3E", "https://app.restream.io")
        case .soop: ("SOOP", "SP", "#2D6CF6", "https://www.sooplive.com")
        case .chzzk: ("CHZZK", "CZ", "#00FFA3", "https://studio.chzzk.naver.com")
        case .bilibili: ("Bilibili Live", "B", "#00A1D6", "https://link.bilibili.com/p/center/index")
        case .picarto: ("Picarto", "P", "#1DA456", "https://picarto.tv")
        case .custom: ("Custom RTMP", "⋯", "#48C9B5", nil)
        }
    }

    public var displayName: String { branding.displayName }
    public var monogram: String { branding.monogram }
    public var accentHex: String { branding.accentHex }
    public var dashboardURL: URL? { branding.dashboard.flatMap(URL.init(string:)) }

    public var defaultIngestURL: String {
        switch self {
        case .youtube: "rtmps://a.rtmps.youtube.com/live2/"
        case .twitch: "rtmps://ingest.global-contribute.live-video.net:443/app/"
        case .kick: "rtmps://fa723fc1b171.global-contribute.live-video.net:443/app/"
        case .facebook: "rtmps://live-api-s.facebook.com:443/rtmp/"
        case .steam: "rtmp://ingest-rtmp.broadcast.steamcontent.com/app/"
        case .vimeo: "rtmps://rtmp-global.cloud.vimeo.com:443/live/"
        case .restream: "rtmp://live.restream.io/live/"
        case .soop: "rtmp://stream.soop.live/app/"
        case .chzzk: "rtmp://global-rtmp.lip2.navercorp.com:8080/relay/"
        case .bilibili: "rtmp://live-push.bilivideo.com/live-bvc/"
        case .picarto: "rtmp://live.us.picarto.tv/golive/"
        // Assigned per account, per event or per session by the service.
        case .x, .instagram, .tiktok, .linkedin, .rumble, .custom: ""
        }
    }

    /// True when the service assigns a server per account or event, so there is nothing to reset to.
    public var requiresAssignedServer: Bool { defaultIngestURL.isEmpty }

    /// The service's own default is plain RTMP (no encrypted ingest is published for it).
    public var defaultIsUnencrypted: Bool { defaultIngestURL.lowercased().hasPrefix("rtmp://") }

    public var setupHint: String {
        switch self {
        case .youtube: "YouTube Studio → Go Live → Stream → copy the stream key."
        case .twitch: "Creator Dashboard → Settings → Stream → copy the Primary Stream Key."
        case .x: "Media Studio → Producer → Sources → create a source, then paste its RTMP/RTMPS URL and stream key."
        case .kick: "Creator Dashboard → Settings → Stream URL & Key. If your dashboard shows a different Stream URL, paste it here."
        case .facebook: "Live Producer → Streaming software → copy the persistent stream key."
        case .instagram: "Instagram on the web → Create → Live video → copy the Stream URL and Stream key for this session."
        case .tiktok: "TikTok LIVE Center (eligible accounts) → Go LIVE → copy the Server URL and Stream key for this session."
        case .linkedin: "Create a LinkedIn Live event → Streaming tool → Custom → copy the Stream URL and Stream key."
        case .rumble: "Rumble → Go Live → set up the stream → copy the Server URL and Stream key it assigns."
        case .steam: "steamcommunity.com/broadcast/rtmp → copy your RTMP token (Broadcasting must be set to Anyone)."
        case .vimeo: "Vimeo → Live event → Stream with RTMP → copy the stream key. Paste a different server if the event shows one."
        case .restream: "Restream dashboard → Streaming setup → copy the stream key. Restream relays to your connected channels."
        case .soop: "SOOP Studio → Broadcast settings → copy the stream key."
        case .chzzk: "CHZZK Studio → Broadcast settings → copy the stream key."
        case .bilibili: "Bilibili Live Center → My Live Room → Start → copy the server address and stream key."
        case .picarto: "Picarto Dashboard → Settings → Stream → copy the stream key."
        case .custom: "Owncast, Amazon IVS, a media server or any other RTMP/RTMPS endpoint."
        }
    }

    /// Encoder limits the service enforces or documents. One encode feeds every destination,
    /// so the strictest enabled destination sets the published stream.
    public var limits: PlatformLimits {
        switch self {
        case .x: PlatformLimits(maxAudioKbps: 128, maxFPSAtOrAbove1080p: 30, soloKeyframeSeconds: 3)
        case .facebook: PlatformLimits(maxVideoKbps: 9_000, maxAudioKbps: 128, maxHeight: 1080)
        case .linkedin: PlatformLimits(maxVideoKbps: 6_000, maxAudioKbps: 128, maxFPS: 30, maxHeight: 1080)
        case .steam: PlatformLimits(maxVideoKbps: 7_000, maxAudioKbps: 128)
        case .soop: PlatformLimits(maxVideoKbps: 8_000)
        case .chzzk: PlatformLimits(maxVideoKbps: 8_000, maxHeight: 1080, maxKeyframeSeconds: 1)
        case .picarto: PlatformLimits(maxVideoKbps: 3_500)
        case .instagram, .tiktok: PlatformLimits(maxHeight: 1080, prefersPortrait: true)
        case .youtube, .twitch, .kick, .rumble, .vimeo, .restream, .bilibili, .custom: PlatformLimits()
        }
    }

    public static func grouped(_ platforms: [StreamingPlatform]) -> [(Category, [StreamingPlatform])] {
        Category.allCases.compactMap { category in
            let members = platforms.filter { $0.category == category }
            return members.isEmpty ? nil : (category, members)
        }
    }
}

public struct PlatformLimits: Equatable, Sendable {
    public var maxVideoKbps: Int?
    public var maxAudioKbps: Int?
    public var maxFPS: Int?
    public var maxFPSAtOrAbove1080p: Int?
    public var maxHeight: Int?
    public var maxKeyframeSeconds: Int?
    /// Keyframe interval to use when this is the only destination.
    public var soloKeyframeSeconds: Int?
    /// The service presents live video vertically; landscape input is letterboxed.
    public var prefersPortrait: Bool

    public init(maxVideoKbps: Int? = nil, maxAudioKbps: Int? = nil, maxFPS: Int? = nil,
                maxFPSAtOrAbove1080p: Int? = nil, maxHeight: Int? = nil, maxKeyframeSeconds: Int? = nil,
                soloKeyframeSeconds: Int? = nil, prefersPortrait: Bool = false) {
        self.maxVideoKbps = maxVideoKbps
        self.maxAudioKbps = maxAudioKbps
        self.maxFPS = maxFPS
        self.maxFPSAtOrAbove1080p = maxFPSAtOrAbove1080p
        self.maxHeight = maxHeight
        self.maxKeyframeSeconds = maxKeyframeSeconds
        self.soloKeyframeSeconds = soloKeyframeSeconds
        self.prefersPortrait = prefersPortrait
    }

    func fpsCap(height: Int) -> Int? {
        let highRes = height >= 1080 ? maxFPSAtOrAbove1080p : nil
        switch (maxFPS, highRes) {
        case let (a?, b?): return min(a, b)
        case let (a?, nil): return a
        case let (nil, b?): return b
        case (nil, nil): return nil
        }
    }
}

/// The single stream StreamShadows publishes to every enabled destination.
public struct PublishingProfile: Equatable, Sendable {
    public struct Note: Equatable, Sendable, Identifiable {
        public let platform: StreamingPlatform
        public let message: String
        public var id: String { platform.rawValue + message }
    }

    public let width: Int
    public let height: Int
    public let fps: Int
    public let videoKbps: Int
    public let audioKbps: Int
    public let keyframeSeconds: Int
    /// Settings lowered for every destination because of one destination's limits.
    public let adjustments: [Note]
    /// Limits StreamShadows cannot apply automatically (resolution, orientation).
    public let warnings: [Note]

    public init(preset: VideoQualityPreset, platforms: [StreamingPlatform], latencyMode: StreamLatencyMode) {
        let unique = platforms.reduce(into: [StreamingPlatform]()) { if !$0.contains($1) { $0.append($1) } }
        width = preset.width
        height = preset.height
        var fps = preset.fps, video = preset.videoBitrateKbps, audio = preset.audioBitrateKbps
        var keyframe = latencyMode == .ultraLow ? 1 : 2
        var adjustments: [Note] = [], warnings: [Note] = []

        for platform in unique {
            let limits = platform.limits
            if let cap = limits.fpsCap(height: min(preset.width, preset.height)), cap < fps { fps = cap }
            if let cap = limits.maxVideoKbps, cap < video { video = cap }
            if let cap = limits.maxAudioKbps, cap < audio { audio = cap }
            if let cap = limits.maxKeyframeSeconds, cap < keyframe { keyframe = cap }
        }
        if unique.count == 1, let solo = unique.first?.limits.soloKeyframeSeconds {
            keyframe = solo
        }

        for platform in unique {
            let limits = platform.limits
            if let cap = limits.fpsCap(height: min(preset.width, preset.height)), cap < preset.fps {
                let effective = fps < cap
                    ? "\(platform.displayName) accepts up to \(cap) fps at this resolution (stream capped at \(fps) fps). Local recording keeps \(preset.fps) fps."
                    : "\(platform.displayName) accepts up to \(cap) fps at this resolution, so every destination receives \(fps) fps. Local recording keeps \(preset.fps) fps."
                adjustments.append(Note(platform: platform, message: effective))
            }
            if let cap = limits.maxVideoKbps, cap < preset.videoBitrateKbps {
                let effective = video < cap
                    ? "\(platform.displayName) accepts up to \(cap.formatted()) kbps video (stream capped at \(video.formatted()) kbps)."
                    : "\(platform.displayName) accepts up to \(cap.formatted()) kbps video, so every destination receives \(video.formatted()) kbps."
                adjustments.append(Note(platform: platform, message: effective))
            }
            if let maxHeight = limits.maxHeight, min(preset.width, preset.height) > maxHeight {
                warnings.append(Note(platform: platform, message:
                    "\(platform.displayName) accepts up to \(maxHeight)p. Choose a \(maxHeight)p preset in Output, or the service may reject or downscale the stream."))
            }
            if limits.prefersPortrait && !preset.portrait {
                warnings.append(Note(platform: platform, message:
                    "\(platform.displayName) shows live video vertically. Landscape output is letterboxed on phones."))
            }
        }

        self.fps = fps
        self.videoKbps = video
        self.audioKbps = audio
        self.keyframeSeconds = keyframe
        self.adjustments = adjustments
        self.warnings = warnings
    }

    public func notes(for platform: StreamingPlatform) -> [Note] {
        (adjustments + warnings).filter { $0.platform == platform }
    }
}
