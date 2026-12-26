import AppKit
import AVFoundation
import SwiftUI
import StudioKit
import VideoShadowsUI
import UniformTypeIdentifiers

/// Problems shown in each room since launch, filtered through a fixed vocabulary. Kept in memory only.
@MainActor
final class SupportLog {
    struct Entry { let date: Date, text: String }
    static let limit = 20
    private(set) var entries: [Room: [Entry]] = [:]

    func add(_ room: Room, _ text: String, at date: Date = Date()) {
        let safe = SupportReport.masked(text)
        guard !safe.isEmpty, entries[room]?.last?.text != safe else { return }
        entries[room, default: []].append(Entry(date: date, text: safe))
        if entries[room, default: []].count > Self.limit { entries[room]?.removeFirst() }
    }
}

/// One plain text file for the whole app. It is written only where the person chooses and is never sent.
/// Messages can name files, projects, addresses or keys, so only words from a fixed list are kept.
enum SupportReport {
    static let hidden = "[hidden]"

    @MainActor
    static func text(workspace: Workspace, now: Date = Date()) -> String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "development"
        let build = info?["CFBundleVersion"] as? String ?? "none"
        let memory = ProcessInfo.processInfo.physicalMemory >> 30
        let system = try? FileManager.default.attributesOfFileSystem(forPath: "/")
        let free = ((system?[.systemFreeSize] as? NSNumber)?.int64Value).map { "\($0 >> 30) GB" } ?? "unknown"
        func access(_ kind: AVMediaType) -> String {
            switch AVCaptureDevice.authorizationStatus(for: kind) {
            case .authorized: "allowed"
            case .notDetermined: "not asked"
            default: "off"
            }
        }
        var lines = [
            "Shadow Studio support report",
            "Created \(now.ISO8601Format())",
            "",
            "Version \(version), build \(build)",
            "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
            "Memory \(memory) GB, startup disk free \(free)",
            "Screen access \(CGPreflightScreenCaptureAccess() ? "allowed" : "off"), microphone \(access(.audio)), camera \(access(.video))",
            "",
            "Rooms"
        ]
        lines += Room.allCases.map { room in
            "\(room.rawValue)\(room == workspace.room ? " (in front)" : ""): \(workspace.supportStatus(of: room) ?? "not opened")"
        }
        lines += ["", "Recent problems", "\(hidden) marks removed text. Names made of ordinary words may remain.",
                  "Review this report and remove private details before sharing."]
        let engine = workspace.downloads?.model.log ?? []
        var any = false
        for room in Room.allCases {
            var entries = workspace.support.entries[room] ?? []
            if room == .download {
                entries += engine.filter { $0.level != "info" }.suffix(SupportLog.limit)
                    .map { SupportLog.Entry(date: $0.date, text: masked($0.message)) }
                entries.sort { $0.date < $1.date }
            }
            for entry in entries where !entry.text.isEmpty {
                any = true
                lines.append("\(entry.date.ISO8601Format()) \(room.rawValue): \(entry.text)")
            }
        }
        if !any { lines.append("None since Shadow Studio opened.") }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Keeps known words and short error codes. Everything else, including anything in quotation marks, is hidden.
    static func masked(_ message: String) -> String {
        var text = String(message.prefix(4000))
        for quoted in ["“[^”]*(”|$)", "\"[^\"]*(\"|$)", "‘[^’]*’", "`[^`]*(`|$)"] {
            text = text.replacingOccurrences(of: quoted, with: " \u{0} ", options: .regularExpression)
        }
        var result: [String] = []
        var previous = ""
        for piece in text.split(whereSeparator: \.isWhitespace) {
            let core = piece.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?()"))
            let word = core.lowercased().replacingOccurrences(of: "'", with: "’")
            let isCode = ["error", "code", "status", "http", "exit"].contains(previous)
                && core.range(of: "^-?[0-9]{1,5}$", options: .regularExpression) != nil
            if core.isEmpty { continue }
            if words.contains(word) || isCode {
                result.append(String(piece))
            } else if result.last != hidden {
                result.append(hidden)
            }
            previous = word
        }
        // Nothing useful is left when no word was recognised.
        return result.allSatisfy { $0 == hidden } ? (result.isEmpty ? "" : hidden) : result.joined(separator: " ")
    }

    /// Plain words from the app's own messages. Never add a name, a place or a subject.
    static let words: Set<String> = Set("""
        a about access after again agent all already an and another any app are as at audio authentication \
        automatic available back backup be because been before being between broadcast but by camera can can’t \
        cancel cancelled cannot capture caption captions change changed check choose clip clips closed code \
        command complete compatible connect connected connection contents copied copy corrupt could couldn’t \
        create created credential credentials damaged data default denied destination details device did didn’t \
        different disconnected disk display do does doesn’t download downloads drive during edit empty encoder \
        engine enough entry error exceed exist existing exists exit expired export failed feed ffmpeg ffprobe file \
        files finish finished folder for format found frame frames free from full has have http import in \
        incomplete index input install interrupted invalid is isn’t it items its keep key keychain large last \
        later less library limit limited link lost low mac macos make may media memory message microphone missing \
        model more moved movie must need needs network new newer no not nothing of off old older on once one only \
        open opened operation option or original other out output over partial password permission permissions \
        photo picture play playable playback point preview previous problem process project quit read reached \
        reconnect reconnecting record recorded recorder recording recordings recover refused remove removed \
        replace reported request required response restart restore result retry room run running same sample save \
        saved scene screen screenshot select selected sending server service settings setup size slow some sound \
        source space speech start started starting status still stop stopped stopping storage stream streaming \
        subtitle subtitles support system take temporary than that the them then there these this time timed \
        timeline to too tool tools track tracks transcript transcription trash try turn unavailable unexpected \
        unexpectedly unfinished unknown unreadable unsupported until up update use used using verified verify \
        version video videotoolbox voice volume wait was were when while window with without write writable written \
        wrong yet you your
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    @MainActor
    static func save(from workspace: Workspace) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Shadow Studio Support.txt"
        panel.allowedContentTypes = [.plainText]
        panel.message = "Nothing is sent. Studio removes the private details it recognizes. Read the file before you share it."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try write(text(workspace: workspace), to: url)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch {
            workspace.issue = "Couldn’t save the support report. Choose a folder you can change and try again."
        }
    }

    static func write(_ text: String, to url: URL) throws {
        try Data(text.utf8).write(to: url, options: .atomic)
    }
}
