import Foundation

enum ArticleURL {
    private static let hostCharacters = CharacterSet(
        charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-:[]"
    )

    static func validated(_ raw: String) -> URL? {
        guard !raw.isEmpty, raw.utf8.count <= 8192,
              !raw.unicodeScalars.contains(where: { $0.value <= 32 || $0.value == 127 || $0 == "\\" }),
              let decoded = raw.removingPercentEncoding,
              !decoded.unicodeScalars.contains(where: { $0.value < 32 || $0.value == 127 || $0 == "\\" }),
              let c = URLComponents(string: raw), ["http", "https"].contains(c.scheme?.lowercased() ?? ""),
              c.user == nil, c.password == nil, let url = c.url, let host = url.host, !host.isEmpty,
              c.port == nil || (1...65535).contains(c.port!),
              host.unicodeScalars.allSatisfy({ hostCharacters.contains($0) }) else { return nil }
        guard let schemeEnd = raw.range(of: "://") else { return nil }
        let authority = raw[schemeEnd.upperBound...].prefix(while: { !"/?#".contains($0) })
        guard !authority.contains("%") else { return nil }
        if !host.contains(":") {
            let labels = (host.hasSuffix(".") ? String(host.dropLast()) : host).split(separator: ".", omittingEmptySubsequences: false)
            guard host.count <= 254, labels.allSatisfy({ !$0.isEmpty && $0.count <= 63 && !$0.hasPrefix("-") && !$0.hasSuffix("-") }) else { return nil }
        }
        return url
    }
    static func requireSafeStory(_ story: [String: Any]) throws {
        let sources = story["sources"] as? [[String: Any]] ?? []
        guard validated(story["url"] as? String ?? "") != nil,
              sources.allSatisfy({ validated($0["url"] as? String ?? "") != nil }) else {
            throw URLError(.unsupportedURL)
        }
    }
}

enum Desk: String, CaseIterable, Identifiable, Codable, Hashable {
    case breaking
    case politics
    case world
    case business
    case markets
    case tech
    case ai
    case science
    case health
    case entertainment
    case sports
    case hackerNews
    case polymarket
    case weather

    var id: String { rawValue }

    /// Desks a fresh library starts with: general news that needs no city,
    /// ticker list or prediction market. The others are one click away in Settings.
    static let starter: Set<Desk> = Set(allCases).subtracting([.markets, .polymarket, .weather])

    private var presentation: (title: String, systemImage: String, hashtags: [String]) {
        switch self {
        case .breaking: ("Breaking", "bolt.fill", ["#Breaking", "#News"])
        case .politics: ("Politics", "building.columns.fill", ["#Politics"])
        case .world: ("World", "globe.americas.fill", ["#WorldNews"])
        case .business: ("Business", "briefcase.fill", ["#Business"])
        case .markets: ("Markets", "chart.line.uptrend.xyaxis", ["#Markets", "#Stocks"])
        case .tech: ("Tech", "laptopcomputer", ["#Technology"])
        case .ai: ("AI", "cpu.fill", ["#AI", "#ArtificialIntelligence"])
        case .science: ("Science", "atom", ["#Science"])
        case .health: ("Health", "heart.fill", ["#Health"])
        case .entertainment: ("Entertainment", "theatermasks.fill", ["#Entertainment"])
        case .sports: ("Sports", "sportscourt.fill", ["#Sports"])
        case .hackerNews: ("Hacker News", "y.circle.fill", ["#HackerNews"])
        case .polymarket: ("Polymarket", "chart.bar.doc.horizontal.fill", ["#Polymarket", "#PredictionMarkets"])
        case .weather: ("Weather", "cloud.sun.fill", ["#Weather"])
        }
    }

    var title: String { presentation.title }
    var systemImage: String { presentation.systemImage }
    var hashtags: [String] { presentation.hashtags }

}

struct Article: Identifiable, Hashable, Codable {
    var id: String
    var desk: Desk
    var title: String
    var url: String
    var source: String
    var published: Date?
    var summary: String
    var tweet: String
    var tweetChars: Int
    var hashtags: [String]
    var extra: [String: String]
    var storyJSON: String? = nil

    var wire: [String: Any] {
        if let storyJSON, let data = storyJSON.data(using: .utf8),
           let story = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { return story }
        var details: [String: Any] = extra
        if let raw = extra["metadata"], let data = raw.data(using: .utf8),
           let metadata = try? JSONSerialization.jsonObject(with: data) { details["metadata"] = metadata }
        return ["id": id, "desk": desk.rawValue, "category": desk.title, "title": title,
            "url": url, "source": source, "published": published.map(DateStamp.stamp) ?? "",
            "summary": summary, "tweet": tweet, "tweet_chars": tweetChars, "hashtags": hashtags, "extra": details]
    }

    static func fromWire(_ value: [String: Any]) throws -> Article {
        guard ArticleURL.validated(value["url"] as? String ?? "") != nil else { throw URLError(.unsupportedURL) }
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        var details: [String: String] = [:]
        for (key, item) in value["extra"] as? [String: Any] ?? [:] {
            if let text = item as? String { details[key] = text }
            else if JSONSerialization.isValidJSONObject(item) {
                details[key] = String(decoding: try JSONSerialization.data(withJSONObject: item, options: [.sortedKeys]), as: UTF8.self)
            }
        }
        return Article(id: value["id"] as? String ?? "", desk: Desk(rawValue: value["desk"] as? String ?? "") ?? .world,
            title: value["title"] as? String ?? "", url: value["url"] as? String ?? "", source: value["source"] as? String ?? "",
            published: DateStamp.parse(value["published"] as? String ?? ""), summary: value["summary"] as? String ?? "",
            tweet: value["tweet"] as? String ?? "", tweetChars: value["tweet_chars"] as? Int ?? 0,
            hashtags: value["hashtags"] as? [String] ?? [], extra: details, storyJSON: String(decoding: data, as: UTF8.self))
    }

    var desks: [Desk] {
        let values = (wire["desks"] as? [String] ?? [desk.rawValue]).compactMap(Desk.init(rawValue:))
        return values.isEmpty ? [desk] : values
    }

    var displayDesks: [Desk] {
        guard let values = wire["display_desks"] as? [String] else { return desks }
        return values.compactMap(Desk.init(rawValue:))
    }

    var host: String {
        URL(string: url)?.host?.replacingOccurrences(of: "www.", with: "") ?? ""
    }
}

struct FeedCacheUpdate: Sendable {
    var url: String
    var etag: String?
    var lastModified: String?
    var body: Data? = nil
    var observedAt: Date? = nil
}

struct DeskResult: Identifiable, Sendable {
    var id: Desk { desk }
    var desk: Desk
    var articles: [Article]
    var skippedOld: Int
    var skippedDup: Int
    var sourceErrors: [String]
    var cacheUpdates: [FeedCacheUpdate] = []
    var quoteUpdates: [(String, String)] = []
    var sourceChecks: [SourceCheck] = []
}

struct FetchReport {
    var started: Date
    var finished: Date
    var freshCount: Int
    var scanned: Int
    var desks: [DeskResult]
}

enum AgentKind: String, Codable {
    case hermes
    case openclaw
}

struct AgentStatus: Equatable {
    var kind: AgentKind
    var label: String
    var detail: String
    var ready: Bool
    var canSend: Bool = false
}

enum UserAgent {
    static let current =
        "ShadowStudio/\(AppPaths.studioVersion) (Macintosh; Apple Silicon; +https://github.com/ShadowfetchStudio)"
}

struct ConditionalResponse {
    var notModified: Bool
    var data: Data
    var etag: String?
    var lastModified: String?
}

enum Net {
    static func data(from url: URL, timeout: TimeInterval = 14, accept: String = "*/*") async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.setValue(UserAgent.current, forHTTPHeaderField: "User-Agent")
        request.setValue(accept, forHTTPHeaderField: "Accept")
        let (data, http) = try await HTTPTransport.receive(request, timeout: timeout, redirects: true)
        guard (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return data
    }

    static func dataConditional(
        from url: URL,
        etag: String?,
        lastModified: String?,
        timeout: TimeInterval = 14,
        accept: String = "*/*"
    ) async throws -> ConditionalResponse {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.setValue(UserAgent.current, forHTTPHeaderField: "User-Agent")
        request.setValue(accept, forHTTPHeaderField: "Accept")
        if let etag, !etag.isEmpty {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }
        if let lastModified, !lastModified.isEmpty {
            request.setValue(lastModified, forHTTPHeaderField: "If-Modified-Since")
        }
        let (data, http) = try await HTTPTransport.receive(request, timeout: timeout, redirects: true)
        if http.statusCode == 304 {
            return ConditionalResponse(
                notModified: true,
                data: Data(),
                etag: http.value(forHTTPHeaderField: "ETag") ?? etag,
                lastModified: http.value(forHTTPHeaderField: "Last-Modified") ?? lastModified
            )
        }
        guard (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return ConditionalResponse(
            notModified: false,
            data: data,
            etag: http.value(forHTTPHeaderField: "ETag"),
            lastModified: http.value(forHTTPHeaderField: "Last-Modified")
        )
    }

    static func json(from url: URL, timeout: TimeInterval = 14) async throws -> Any {
        let data = try await data(from: url, timeout: timeout, accept: "application/json")
        return try JSONSerialization.jsonObject(with: data)
    }
}

enum HTMLText {
    private static let brRegex = try! NSRegularExpression(pattern: "<br\\s*/?>", options: .caseInsensitive)
    private static let pEndRegex = try! NSRegularExpression(pattern: "</p>", options: .caseInsensitive)
    private static let tagRegex = try! NSRegularExpression(pattern: "<[^<>]+>")
    private static let namedEntities: [Substring: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "mdash": "—", "ndash": "–", "rsquo": "’", "lsquo": "‘", "rdquo": "”", "ldquo": "“",
        "hellip": "…", "bull": "•", "middot": "·", "copy": "©", "reg": "®", "trade": "™"
    ]

    static func strip(_ raw: String) -> String {
        var text = raw
        if text.utf8.contains(0x3C) { // '<'
            let fullRange = NSRange(text.startIndex..., in: text)
            text = brRegex.stringByReplacingMatches(in: text, range: fullRange, withTemplate: "\n")
            text = pEndRegex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "\n")
            text = tagRegex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        }
        if text.utf8.contains(0x26) { // '&'
            text = decodeEntities(text)
        }
        return collapseWhitespace(text)
    }

    private static func decodeEntities(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.utf8.count)
        var rest = text[...]
        while let amp = rest.firstIndex(of: "&") {
            result += rest[..<amp]
            let afterAmp = rest.index(after: amp)
            if let semi = rest[afterAmp...].prefix(12).firstIndex(of: ";") {
                let token = rest[afterAmp..<semi]
                if let replacement = namedEntities[token] {
                    result += replacement
                    rest = rest[rest.index(after: semi)...]
                    continue
                }
                if token.hasPrefix("#") {
                    let num = token.dropFirst()
                    let code: UInt32?
                    if num.hasPrefix("x") || num.hasPrefix("X") {
                        code = UInt32(num.dropFirst(), radix: 16)
                    } else {
                        code = UInt32(num, radix: 10)
                    }
                    if let code, let scalar = UnicodeScalar(code) {
                        result.append(Character(scalar))
                        rest = rest[rest.index(after: semi)...]
                        continue
                    }
                }
            }
            result.append("&")
            rest = rest[afterAmp...]
        }
        result += rest
        return result
    }

    private static func collapseWhitespace(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.utf8.count)
        var inSpace = true
        for scalar in text.unicodeScalars {
            if scalar.properties.isWhitespace {
                if !inSpace {
                    result.append(" ")
                    inSpace = true
                }
            } else {
                result.unicodeScalars.append(scalar)
                inSpace = false
            }
        }
        if result.last == " " { result.removeLast() }
        return result
    }
}

enum CanonicalURL {
    private static let escapes = try! NSRegularExpression(pattern: "%[0-9a-fA-F]{2}")
    /// Identity v2. Query order, duplicate keys, flags, plus signs and path slashes are significant.
    static func fingerprint(_ input: String) -> String {
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: raw), let scheme = components.scheme?.lowercased(),
            ["http", "https"].contains(scheme), var host = components.url?.host?.lowercased(), !host.isEmpty else { return raw }
        if host.contains(":") && !host.hasPrefix("[") { host = "[" + host + "]" }
        if let port = components.port, !((scheme == "http" && port == 80) || (scheme == "https" && port == 443)) { host += ":\(port)" }
        func uppercaseEscapes(_ value: String) -> String {
            var result = value
            for match in escapes.matches(in: value, range: NSRange(value.startIndex..., in: value)).reversed() {
                if let range = Range(match.range, in: result) { result.replaceSubrange(range, with: String(result[range]).uppercased()) }
            }
            return result
        }
        let path = components.percentEncodedPath == "/" ? "" : uppercaseEscapes(components.percentEncodedPath)
        let fields = (components.percentEncodedQuery ?? "").split(separator: "&", omittingEmptySubsequences: false).filter { field in
            let rawName = field.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
            let name = (rawName.removingPercentEncoding ?? rawName).lowercased()
            return !(name.hasPrefix("utm_") || ["fbclid", "gclid", "ocid"].contains(name))
        }.map { uppercaseEscapes(String($0)) }
        let query = fields.joined(separator: "&")
        return scheme + "://" + host + path + (query.isEmpty ? "" : "?" + query)
    }
}

enum DateStamp {
    // These value-type strategies avoid constructing formatters for every
    // observation, row and revision in the retained library.
    private static let whole = Date.ISO8601FormatStyle(includingFractionalSeconds: false)
    private static let fractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    // A shared ISO8601DateFormatter keeps journal text byte-identical (it rounds to
    // the millisecond before dropping fractions; the format style truncates). The
    // lock covers the class's undocumented thread safety.
    nonisolated(unsafe) private static let stampFormatter = ISO8601DateFormatter()
    private static let stampLock = NSLock()

    /// The same text as `ISO8601DateFormatter().string(from:)`, without building a formatter each time.
    static func stamp(_ date: Date) -> String { stampLock.withLock { stampFormatter.string(from: date) } }

    static func parse(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        if let date = try? (raw.contains(".") ? fractional : whole).parse(raw) { return date }
        let reader = DateFormatter()
        reader.locale = Locale(identifier: "en_US_POSIX")
        // A date without a time zone is read as UTC.
        reader.timeZone = TimeZone(secondsFromGMT: 0)
        // Two-digit years cover 1950 to 2049, as in the mail date standard.
        reader.twoDigitStartDate = Date(timeIntervalSince1970: -631_152_000)
        let text: String, formats: [String]
        let start = Array(raw.utf8.prefix(5))
        if start.count == 5, start[4] == UInt8(ascii: "-"), start[..<4].allSatisfy({ (48...57).contains($0) }) {
            (text, formats) = (raw, w3cFormats)
        } else {
            (text, formats) = (withoutWeekday(raw), mailFormats)
        }
        for format in formats {
            reader.dateFormat = format
            if let date = reader.date(from: text) { return date }
        }
        return nil
    }

    private static let mailFormats = [
        "dd MMM yy HH:mm:ss Z", "dd MMM yy HH:mm:ss zzz", "dd MMM yy HH:mm Z", "dd MMM yy HH:mm zzz",
        "dd MMM yy HH:mm:ss", "dd MMM yy HH:mm"
    ]
    private static let w3cFormats = [
        "yyyy-MM-dd HH:mm:ss Z", "yyyy-MM-dd'T'HH:mm:ssZ", "yyyy-MM-dd'T'HH:mmXXXXX", "yyyy-MM-dd'T'HH:mmZ",
        "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd HH:mm", "yyyy-MM-dd"
    ]
    private static let weekdays: Set<String> = [
        "mon", "tue", "wed", "thu", "fri", "sat", "sun",
        "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"
    ]

    /// The weekday is optional and adds nothing to a full date.
    private static func withoutWeekday(_ raw: String) -> String {
        guard let comma = raw.firstIndex(of: ","), weekdays.contains(raw[..<comma].lowercased()) else { return raw }
        return raw[raw.index(after: comma)...].trimmingCharacters(in: .whitespaces)
    }

    static func age(_ date: Date?) -> String {
        guard let date else { return "undated" }
        let minutes = Int(Date().timeIntervalSince(date) / 60)
        if minutes < 1 { return "just now" }
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h ago" }
        return "\(hours / 24)d ago"
    }
}
