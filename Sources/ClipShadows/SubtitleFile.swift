import Foundation

/// Plain text and timing interchange. Rich placement and style metadata belong to the editor.
enum SubtitleFile {
    enum Format: String, CaseIterable, Identifiable {
        case srt, vtt
        var id: String { rawValue }
        var name: String { self == .srt ? "SubRip" : "WebVTT" }
    }

    struct Contents {
        var cues: [CaptionCue] = []
        /// Cues with a time but no text. They are left out and reported.
        var emptyCues = 0
    }

    static func parse(_ string: String, style: CaptionStyle = .cleanBox) throws -> [CaptionCue] {
        try read(string, style: style).cues
    }

    static func read(_ string: String, style: CaptionStyle = .cleanBox) throws -> Contents {
        let lines = string.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}"))
            .replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
        guard lines.contains(where: { $0.contains("-->") }) else {
            throw EditorError(lines.first?.hasPrefix("WEBVTT") == true ? "No subtitle cues were found. Choose a file with captions."
                : "This isn’t a subtitle file. Choose an .srt or .vtt file with a time for each caption.")
        }
        let isVTT = lines.first { !isBlank($0) }?.hasPrefix("WEBVTT") == true
        var contents = Contents()
        for (index, block) in blocks(lines, isVTT: isVTT).enumerated() {
            if isVTT && (index == 0 || block[0] == "STYLE" || block[0] == "REGION" ||
                         block[0] == "NOTE" || block[0].hasPrefix("NOTE ")) { continue }
            let timingRow = block[0].contains("-->") ? 0 : 1
            guard block.count > timingRow, let time = timing(block[timingRow]) else {
                throw EditorError("Check the timing and text in subtitle block \(index + 1). No captions were added.")
            }
            let text = block.dropFirst(timingRow + 1).map(plainText).filter { !isBlank($0) }.joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { contents.emptyCues += 1; continue }
            contents.cues.append(CaptionCue(id: UUID(), text: text, startTime: time.start, endTime: time.end, style: style))
        }
        guard !contents.cues.isEmpty else {
            throw EditorError("Every caption in this file is empty. Choose a file with caption text.")
        }
        contents.cues.sort { $0.startTime < $1.startTime }
        return contents
    }

    private static func isBlank(_ line: String) -> Bool { line.allSatisfy(\.isWhitespace) }

    /// Only an empty line ends a cue. Automatic captions put a line with one space inside a cue,
    /// so such a line ends it only when another cue starts right after it.
    /// A second time also starts a cue, because some files leave out the empty line.
    private static func blocks(_ lines: [String], isVTT: Bool) -> [[String]] {
        var result: [[String]] = []
        var block: [String] = []
        for (index, line) in lines.enumerated() {
            func startsCue() -> Bool {
                let next = lines[(index + 1)...].prefix(2)
                guard let first = next.first else { return true }
                return timing(first) != nil || (!isBlank(first) && next.dropFirst().first.flatMap(timing) != nil)
            }
            var isHeader: Bool { isVTT && result.isEmpty }
            func startsNextCue() -> Bool {
                guard let first = block.first else { return false }
                if isHeader { return true }
                if isVTT, first == "STYLE" || first == "REGION" || first == "NOTE" || first.hasPrefix("NOTE ") { return false }
                return block.prefix(2).contains(where: isTimingRow)
            }
            if line.isEmpty || (isBlank(line) && (block.isEmpty || startsCue())) {
                if !block.isEmpty { result.append(block) }
                block = []
            } else if isTimingRow(line), startsNextCue() {
                // The cue number belongs to the next cue, but only in a file that numbers its cues.
                let numbered = !isTimingRow(block[0]) && block.count > (isHeader ? 1 : 2)
                let number = numbered && block.last!.allSatisfy(\.isWholeNumber) ? [block.removeLast()] : []
                result.append(block)
                block = number + [line]
            } else {
                block.append(line)
            }
        }
        if !block.isEmpty { result.append(block) }
        return result
    }

    /// Has the shape of a cue's times, even if they are wrong. Wrong times are refused, not shown as text.
    private static func isTimingRow(_ line: String) -> Bool {
        line.contains("-->") && line.range(of: #"^\s*[\d:]*\d:\d+[.,]\d+\s*-->\s*[\d:]*\d:\d+[.,]\d+"#, options: .regularExpression) != nil
    }

    private static func timing(_ line: String) -> (start: Double, end: Double)? {
        let parts = line.components(separatedBy: "-->")
        guard parts.count == 2,
              let start = seconds(parts[0].trimmingCharacters(in: .whitespaces)),
              let out = parts[1].split(whereSeparator: \.isWhitespace).first,
              let end = seconds(String(out)), end > start, end <= 31 * 24 * 3600 else { return nil }
        return (start, end)
    }

    /// Removes the tags SubRip and WebVTT define, then decodes entities once. Other text with
    /// `<` or `&` is kept. Tags go first, so an encoded `&lt;i&gt;` stays visible text.
    private static func plainText(_ line: String) -> String {
        let tags = #"</?(?:c|i|b|u|s|v|lang|ruby|rt|font|span)(?:[.\s][^>]*)?>|<(?:\d+:)?\d{2}:\d{2}\.\d{3}>|\{\\[^}]*\}"#
        let text = line.replacingOccurrences(of: tags, with: "", options: [.regularExpression, .caseInsensitive])
        guard text.contains("&") else { return text }
        var result = "", rest = text[...]
        while let start = rest.firstIndex(of: "&") {
            result += rest[..<start]
            rest = rest[start...]
            if let end = rest.prefix(12).firstIndex(of: ";"), let character = entity(rest[rest.index(after: start)..<end]) {
                result += character
                rest = rest[rest.index(after: end)...]
            } else {
                result += "&"
                rest = rest.dropFirst()
            }
        }
        return result + rest
    }

    private static func entity(_ name: Substring) -> String? {
        let named = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}", "lrm": "\u{200E}", "rlm": "\u{200F}"]
        if let character = named[name.lowercased()] { return character }
        guard name.hasPrefix("#") else { return nil }
        let number = name.dropFirst()
        let code = number.lowercased().hasPrefix("x") ? UInt32(number.dropFirst(), radix: 16) : UInt32(number)
        return code.flatMap { $0 >= 0x20 ? Unicode.Scalar($0) : nil }.map { String($0) }
    }

    private static func seconds(_ string: String) -> Double? {
        let parts = string.replacingOccurrences(of: ",", with: ".").split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[1].count == 3, parts[1].allSatisfy(\.isNumber), let ms = Int(parts[1]) else { return nil }
        let fields = parts[0].split(separator: ":", omittingEmptySubsequences: false)
        guard (2...3).contains(fields.count), fields.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }),
              let seconds = Int(fields.last!), seconds < 60, let minutes = Int(fields[fields.count - 2]), minutes < 60,
              let hours = fields.count == 3 ? Int(fields[0]) : 0, hours <= 744 else { return nil }
        return Double(hours * 3600 + minutes * 60 + seconds) + Double(ms) / 1000
    }

    static func serialize(_ cues: [CaptionCue], as format: Format) throws -> String {
        guard !cues.isEmpty else { throw EditorError("Add captions before exporting subtitles.") }
        var blocks: [String] = format == .vtt ? ["WEBVTT"] : []
        for (i, cue) in cues.sorted(by: { $0.startTime < $1.startTime }).enumerated() {
            let text = cue.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, cue.startTime >= 0, cue.endTime > cue.startTime, cue.endTime <= 31 * 24 * 3600 else {
                throw EditorError("Caption \(i + 1) has no text or its times aren’t valid. Fix it in Captions, then export again.")
            }
            let start = Int((cue.startTime * 1000).rounded())
            let end = max(start + 1, Int((cue.endTime * 1000).rounded()))
            let prefix = format == .srt ? "\(i + 1)\n" : ""
            let body = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: "\n")
            blocks.append("\(prefix)\(timestamp(start, format)) --> \(timestamp(end, format))\n\(body)")
        }
        return blocks.joined(separator: "\n\n") + "\n"
    }

    private static func timestamp(_ ms: Int, _ format: Format) -> String {
        let time = String(format: "%02d:%02d:%02d", ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60)
        return time + (format == .srt ? "," : ".") + String(format: "%03d", ms % 1000)
    }
}

extension ClipProject {
    /// Generated text follows the source range that produced it. Imported and manual text
    /// stays at absolute timeline positions. Split a crossing cue at the new boundary.
    mutating func remapCaptions(from original: TimelineClip, to replacements: [TimelineClip]) {
        guard captions.contains(where: { $0.linkedClipID == original.id }) else { return }
        var result: [CaptionCue] = []
        for cue in captions {
            guard cue.linkedClipID == original.id else { result.append(cue); continue }
            let start = original.sourceStart + (cue.startTime - original.timelineStart) * original.speed
            let end = original.sourceStart + (cue.endTime - original.timelineStart) * original.speed
            var usedID = false
            for clip in replacements {
                let lower = max(start, clip.sourceStart)
                let upper = min(end, clip.sourceEnd)
                guard upper - lower > 0.00001 else { continue }
                var copy = cue
                if usedID { copy.id = UUID() }
                usedID = true
                copy.linkedClipID = clip.id
                copy.startTime = clip.timelineStart + (lower - clip.sourceStart) / clip.speed
                copy.endTime = clip.timelineStart + (upper - clip.sourceStart) / clip.speed
                result.append(copy)
            }
        }
        captions = result.sorted { $0.startTime < $1.startTime }
    }
}
