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
        let trimmed = string.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}"))
        let normalized = trimmed.utf8.contains(0x0D)
            ? trimmed.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            : trimmed
        let lines = normalized.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.contains(where: hasArrow) else {
            throw EditorError(lines.first?.hasPrefix("WEBVTT") == true ? "No subtitle cues were found. Choose a file with captions."
                : "This isn’t a subtitle file. Choose an .srt or .vtt file with a time for each caption.")
        }
        let isVTT = lines.first { !isBlank($0) }?.hasPrefix("WEBVTT") == true
        var contents = Contents()
        for (index, block) in blocks(lines, isVTT: isVTT).enumerated() {
            if isVTT && (index == 0 || block[0] == "STYLE" || block[0] == "REGION" ||
                         block[0] == "NOTE" || block[0].hasPrefix("NOTE ")) { continue }
            let timingRow = hasArrow(block[0]) ? 0 : 1
            guard block.count > timingRow, let time = timing(block[timingRow]) else {
                throw EditorError("Check the timing and text in subtitle block \(index + 1). No captions were added.")
            }
            var bodyLines: [String] = []
            for raw in block.dropFirst(timingRow + 1) {
                let cleaned = plainText(raw)
                if !isBlank(cleaned[...]) { bodyLines.append(cleaned) }
            }
            let text = bodyLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { contents.emptyCues += 1; continue }
            contents.cues.append(CaptionCue(id: UUID(), text: text, startTime: time.start, endTime: time.end, style: style))
        }
        guard !contents.cues.isEmpty else {
            throw EditorError("Every caption in this file is empty. Choose a file with caption text.")
        }
        contents.cues.sort { $0.startTime < $1.startTime }
        return contents
    }

    private static func isBlank(_ line: Substring) -> Bool { line.allSatisfy(\.isWhitespace) }

    /// Fast UTF-8 search for "-->", avoiding Foundation bridging on every line.
    private static func arrowRange(in line: Substring) -> Range<String.Index>? {
        let utf8 = line.utf8
        var i = utf8.startIndex
        let end = utf8.endIndex
        while i < end {
            if utf8[i] == 0x2D { // '-'
                let i1 = utf8.index(after: i)
                if i1 < end && utf8[i1] == 0x2D {
                    let i2 = utf8.index(after: i1)
                    if i2 < end && utf8[i2] == 0x3E { // '>'
                        return i..<utf8.index(after: i2)
                    }
                }
            }
            i = utf8.index(after: i)
        }
        return nil
    }

    private static func hasArrow(_ line: Substring) -> Bool { arrowRange(in: line) != nil }

    /// Only an empty line ends a cue. Automatic captions put a line with one space inside a cue,
    /// so such a line ends it only when another cue starts right after it.
    /// A second time also starts a cue, because some files leave out the empty line.
    private static func blocks(_ lines: [Substring], isVTT: Bool) -> [[Substring]] {
        var result: [[Substring]] = []
        var block: [Substring] = []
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

    private static let timingRegex = try! NSRegularExpression(
        pattern: #"^\s*[\d:]*\d:\d+[.,]\d+\s*-->\s*[\d:]*\d:\d+[.,]\d+"#
    )
    private static let tagRegex = try! NSRegularExpression(
        pattern: #"</?(?:c|i|b|u|s|v|lang|ruby|rt|font|span)(?:[.\s][^>]*)?>|<(?:\d+:)?\d{2}:\d{2}\.\d{3}>|\{\\[^}]*\}"#,
        options: .caseInsensitive
    )
    private static let namedEntities: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'",
        "nbsp": "\u{A0}", "lrm": "\u{200E}", "rlm": "\u{200F}"
    ]

    /// Has the shape of a cue's times, even if they are wrong. Wrong times are refused, not shown as text.
    private static func isTimingRow(_ line: Substring) -> Bool {
        guard hasArrow(line) else { return false }
        if timing(line) != nil { return true }
        let full = String(line)
        let range = NSRange(full.startIndex..<full.endIndex, in: full)
        return timingRegex.firstMatch(in: full, range: range) != nil
    }

    private static func timing(_ line: Substring) -> (start: Double, end: Double)? {
        guard let arrow = arrowRange(in: line) else { return nil }
        let after = line[arrow.upperBound...]
        guard !hasArrow(after) else { return nil }
        let left = line[..<arrow.lowerBound].drop(while: \.isWhitespace)
        var leftEnd = left.endIndex
        while leftEnd > left.startIndex {
            let prev = left.index(before: leftEnd)
            guard left[prev].isWhitespace else { break }
            leftEnd = prev
        }
        let startSub = left[..<leftEnd]
        let rightLeading = after.drop(while: \.isWhitespace)
        let outSub = rightLeading.prefix(while: { !$0.isWhitespace })
        guard let start = seconds(startSub), let end = seconds(outSub),
              end > start, end <= 31 * 24 * 3600 else { return nil }
        return (start, end)
    }

    /// Removes the tags SubRip and WebVTT define, then decodes entities once. Other text with
    /// `<` or `&` is kept. Tags go first, so an encoded `&lt;i&gt;` stays visible text.
    private static func plainText(_ line: Substring) -> String {
        let utf8 = line.utf8
        let hasMarkup = utf8.contains(0x3C) || utf8.contains(0x7B) // '<' or '{'
        let text: String
        if hasMarkup {
            let full = String(line)
            let range = NSRange(full.startIndex..<full.endIndex, in: full)
            text = tagRegex.stringByReplacingMatches(in: full, range: range, withTemplate: "")
        } else {
            text = String(line)
        }
        guard text.utf8.contains(0x26) else { return text } // '&'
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
        if let character = namedEntities[name.lowercased()] { return character }
        guard name.hasPrefix("#") else { return nil }
        let number = name.dropFirst()
        let code = number.lowercased().hasPrefix("x") ? UInt32(number.dropFirst(), radix: 16) : UInt32(number)
        return code.flatMap { $0 >= 0x20 ? Unicode.Scalar($0) : nil }.map { String($0) }
    }

    private static func seconds(_ string: Substring) -> Double? {
        let utf8 = string.utf8
        var i = utf8.startIndex
        let end = utf8.endIndex
        guard i < end else { return nil }

        func readDigits(maxCount: Int = 8) -> (value: Int, count: Int)? {
            var value = 0, count = 0
            while i < end {
                let b = utf8[i]
                guard b >= 0x30 && b <= 0x39 else { break }
                count += 1
                guard count <= maxCount else { return nil }
                value = value * 10 + Int(b - 0x30)
                i = utf8.index(after: i)
            }
            return count > 0 ? (value, count) : nil
        }

        guard let first = readDigits() else { return nil }
        guard i < end, utf8[i] == 0x3A else { return nil } // ':'
        i = utf8.index(after: i)
        guard let second = readDigits() else { return nil }

        let hours: Int, minutes: Int, secs: Int
        if i < end && utf8[i] == 0x3A { // ':'
            i = utf8.index(after: i)
            guard let third = readDigits() else { return nil }
            hours = first.value; minutes = second.value; secs = third.value
        } else {
            hours = 0; minutes = first.value; secs = second.value
        }
        guard hours <= 744, minutes < 60, secs < 60 else { return nil }
        guard i < end, utf8[i] == 0x2E || utf8[i] == 0x2C else { return nil } // '.' or ','
        i = utf8.index(after: i)
        guard let frac = readDigits(maxCount: 3), frac.count == 3, i == end else { return nil }
        return Double(hours * 3600 + minutes * 60 + secs) + Double(frac.value) / 1000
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
