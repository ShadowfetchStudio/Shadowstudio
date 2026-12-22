import Foundation
import Testing

/// Small words need 4.5:1, which the Mac's vivid colors don't reach in light mode. Symbols may keep theirs.
@Test func voiceWordsUseReadableInks() throws {
    func vividWords(in source: String) -> [String] {
        let vivid = /foregroundStyle\([^\n]*\.(?:orange|red|green|yellow)\b/
        var words = false
        return source.split(separator: "\n").compactMap { line in
            let code = line.trimmingCharacters(in: .whitespaces)
            // A line that starts with a dot still styles the view above it.
            if !code.hasPrefix(".") {
                let head = code.components(separatedBy: "foregroundStyle(")[0]
                let last = [("Text(", true), ("Label(", true), ("Image(", false)].compactMap { name, isText in
                    head.range(of: name, options: .backwards).map { ($0.lowerBound, isText) }
                }.max { $0.0 < $1.0 }
                words = last?.1 ?? false
            }
            return words && code.contains(vivid) ? code : nil
        }
    }
    #expect(vividWords(in: "Text(a)\n    .foregroundStyle(bad ? Color.red : .primary)").count == 1)
    #expect(vividWords(in: "Image(systemName: a)\n    .foregroundStyle(.orange)").isEmpty)
    let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Sources/VoiceShadows")
    let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "swift" }
    #expect(files.count > 10)
    for file in files {
        for line in vividWords(in: try String(contentsOf: file, encoding: .utf8)) {
            Issue.record("\(file.lastPathComponent): \(line)")
        }
    }
}
