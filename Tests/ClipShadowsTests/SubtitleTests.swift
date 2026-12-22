import Foundation
import Testing
@testable import ClipShadows

@Suite(.hangGuard)
struct SubtitleTests {
    @Test func importsUTF8BOMMultilineAndUnorderedCues() throws {
        let input = "\u{feff}1\r\n00:01:00,250 --> 00:01:01,880\r\n最後の行\r\n\r\n2\r\n00:00:00,000 --> 00:00:03,005\r\nOlá!\r\nTwo lines\r\n"
        let cues = try SubtitleFile.parse(input)
        #expect(cues.map(\.text) == ["Olá!\nTwo lines", "最後の行"])
        #expect(cues.last?.startTime == 60.25)
        for format in SubtitleFile.Format.allCases {
            let text = try SubtitleFile.serialize(cues, as: format)
            let decoded = try SubtitleFile.parse(text)
            #expect(decoded.map(\.text) == cues.map(\.text))
            #expect(decoded.map(\.endTime) == cues.map(\.endTime))
        }
    }

    @Test func webVTTNotesIdentifiersAndPositionSettings() throws {
        let source = """
        WEBVTT

        NOTE local annotations
        ignored

        cue-1
        00:04.045 --> 00:06.000 line:80% align:center
        Hello
        """
        let parsed = try SubtitleFile.parse(source)
        #expect(parsed.count == 1)
        #expect(parsed.first?.startTime == 4.045)
        #expect(parsed.first?.text == "Hello")
    }

    /// The shape of automatic web captions: a line with one space, word times and class tags.
    @Test func automaticCaptionsImport() throws {
        let source = "WEBVTT\nKind: captions\nLanguage: en\n\n" +
            "00:00:00.160 --> 00:00:02.389 align:start position:0%\n \nwelcome<00:00:00.480><c> to</c><00:00:00.640><c> the show</c>\n\n" +
            "00:00:02.389 --> 00:00:02.399 align:start position:0%\nwelcome to the show\n \n\n"
        let cues = try SubtitleFile.parse(source)
        #expect(cues.map(\.text) == ["welcome to the show", "welcome to the show"])
        #expect(cues.first?.startTime == 0.16)
    }

    @Test func markupIsRemovedAndEntitiesAreDecoded() throws {
        let vtt = "WEBVTT\n\n00:01.000 --> 00:02.000\n<v Ana>Fish &amp; chips</v>\n<i.loud>5 &lt; 6</i>&nbsp;ok\n"
        #expect(try SubtitleFile.parse(vtt).map(\.text) == ["Fish & chips\n5 < 6\u{A0}ok"])
        let srt = "1\n00:00:01,000 --> 00:00:02,000\n{\\an8}<font color=\"#ffffff\"><b>Bold</b></font> <I>and</I> plain\n"
        #expect(try SubtitleFile.parse(srt).map(\.text) == ["Bold and plain"])
        // Text that only looks like markup stays, and an encoded tag is text, not a tag.
        let odd = "1\n00:00:01,000 --> 00:00:02,000\nI <3 you & 2 < 3 > 1 &amp;lt; &lt;i&gt; &unknown; {smiles} &#39;ok&#x27;\n"
        #expect(try SubtitleFile.parse(odd).map(\.text) == ["I <3 you & 2 < 3 > 1 &lt; <i> &unknown; {smiles} 'ok'"])
    }

    @Test func aSpaceBetweenCuesStillSeparatesThem() throws {
        let srt = "1\n00:00:01,000 --> 00:00:02,000\nOne\n \n2\n00:00:03,000 --> 00:00:04,000\nTwo\n\t\n00:00:05,000 --> 00:00:06,000\nThree\n"
        #expect(try SubtitleFile.parse(srt).map(\.text) == ["One", "Two", "Three"])
    }

    /// Some files leave out the empty line. The next number and times must not become caption text.
    @Test func aMissingEmptyLineStillStartsANewCue() throws {
        let one = "00:00:01,000 --> 00:00:02,000", two = "00:00:03,000 --> 00:00:04,000", three = "00:00:05,000 --> 00:00:06,000"
        func texts(_ source: String) throws -> [String] { try SubtitleFile.parse(source).map(\.text) }
        #expect(try texts("1\n\(one)\nOne\n2\n\(two)\nTwo\n3\n\(three)\nThree\n") == ["One", "Two", "Three"])
        #expect(try texts("\(one)\nOne\n\(two)\nTwo\n") == ["One", "Two"])
        #expect(try texts("1\n\(one)\n2\n\(two)\nTwo\n") == ["Two"], "the first cue is empty")
        // Without cue numbers, a number is something a person said.
        #expect(try texts("\(one)\nAnd now\n10\n\(two)\nTwo\n") == ["And now\n10", "Two"])
        #expect(try texts("1\n\(one)\nLevel\n10\nA --> B\n") == ["Level\n10\nA --> B"])
        let vtt = "00:01.000 --> 00:02.000", next = "00:03.000 --> 00:04.000"
        #expect(try texts("WEBVTT\n\(vtt)\nOne\n\(next) line:80%\nTwo\n") == ["One", "Two"])
        #expect(try texts("WEBVTT\n\nNOTE\n\(vtt)\nnot a cue\n\(next)\nnot one either\n\n\(next)\nTwo\n") == ["Two"])
        // A time that is wrong is named, not shown as text.
        for bad in ["00:00:09,000 --> 00:00:04,000", "00:00:03,00 --> 00:00:04,000"] {
            #expect(throws: EditorError("Check the timing and text in subtitle block 2. No captions were added.")) {
                try SubtitleFile.parse("1\n\(one)\nOne\n2\n\(bad)\nTwo\n")
            }
        }
    }

    @Test func oneEmptyCueDoesNotRefuseTheFile() throws {
        let srt = "1\n00:00:01,000 --> 00:00:02,000\nOne\n\n2\n00:00:03,000 --> 00:00:04,000\n\n3\n00:00:05,000 --> 00:00:06,000\n<i></i>\n\n4\n00:00:07,000 --> 00:00:08,000\nFour\n"
        #expect(try SubtitleFile.parse(srt).map(\.text) == ["One", "Four"])
    }

    @Test @MainActor func skippedCuesAreReported() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let file = fixture.root.appending(path: "gaps.srt")
        try "1\n00:00:01,000 --> 00:00:02,000\nOne\n\n2\n00:00:03,000 --> 00:00:04,000\n\n".write(to: file, atomically: true, encoding: .utf8)
        editor.importSubtitles(file)
        await editor.toolTask?.value
        #expect(editor.project.captions.map(\.text) == ["One"])
        #expect(editor.statusBanner == "Imported 1 caption. Skipped 1 empty cue.")
        #expect(editor.errorBanner == nil)
    }

    @Test func otherFilesAreRefusedWithAReason() {
        func reason(_ text: String) -> String? {
            do { _ = try SubtitleFile.parse(text); return nil } catch { return error.localizedDescription }
        }
        #expect(reason("Dear Ana,\n\nSee you at noon.\n") == "This isn’t a subtitle file. Choose an .srt or .vtt file with a time for each caption.")
        #expect(reason("") == "This isn’t a subtitle file. Choose an .srt or .vtt file with a time for each caption.")
        #expect(reason("1\n00:00:01,000 --> 00:00:02,000\nOne\n\n2\n00:00:09,000 --> 00:00:04,000\nTwo\n")
                == "Check the timing and text in subtitle block 2. No captions were added.")
        #expect(reason("1\n00:00:01,000 --> 00:00:02,000\n\n") == "Every caption in this file is empty. Choose a file with caption text.")
    }

    @Test func roundingCarriesAndBlankCuesAreReported() throws {
        let cue = CaptionCue(id: UUID(), text: "Roll over", startTime: 59.9999, endTime: 3599.9999)
        let srt = try SubtitleFile.serialize([cue], as: .srt)
        #expect(srt.contains("00:01:00,000 --> 01:00:00,000"))
        #expect(throws: EditorError.self) { try SubtitleFile.parse("1\n00:00:02,00 --> 00:00:01,000\nbad") }
        #expect(throws: EditorError.self) { try SubtitleFile.parse("1\n00:00:01,000 --> 00:00:01,000\nbad") }
        #expect(throws: EditorError.self) { try SubtitleFile.parse("1\n00:00:01,000 --> 00:00:04,000\nok\n\nbad") }
        #expect(throws: EditorError.self) { try SubtitleFile.parse("WEBVTT\n\n") }
        #expect(throws: EditorError.self) {
            try SubtitleFile.serialize([CaptionCue(id: UUID(), text: " ", startTime: 0, endTime: 1)], as: .srt)
        }
    }

    @Test func retimedSpeechFitsAtTheCorrectOffset() throws {
        var clip = Fixture.project().clips[1]
        clip.speed = 2
        let words = [SpokenWord(text: "one", start: 0.4, duration: 0.4),
                     SpokenWord(text: "two", start: 1.0, duration: 0.2),
                     SpokenWord(text: "three", start: 4.8, duration: 0.6)]
        let cues = SmartAutoTools.group(words, for: clip, style: .cleanBox, wordsPerCue: 2)
        try #require(cues.count == 2)
        #expect(cues[0].text == "one two")
        #expect(cues[0].startTime == 5.2)
        #expect(cues[0].endTime == 5.6)
        #expect(cues[1].endTime == clip.timelineEnd)
        #expect(cues[0].linkedClipID == clip.id)
    }

    @Test func generatedCaptionsFollowEditsWhileManualCuesStayFixed() throws {
        var project = Fixture.project()
        var clip = project.clips[0]
        var cue = CaptionCue(id: UUID(), text: "linked", startTime: 1, endTime: 4)
        cue.linkedClipID = clip.id
        let manual = CaptionCue(id: UUID(), text: "fixed", startTime: 0, endTime: 1)
        project.captions = [manual, cue]
        clip.speed = 2
        project.updateClip(clip)
        #expect(project.captions.last?.startTime == 0.5)
        #expect(project.captions.last?.endTime == 2)
        let right = project.split(clip.id, at: 1)
        #expect(project.captions.count == 3)
        #expect(project.captions.last?.linkedClipID == right)
        #expect(project.captions.last?.startTime == 1)
        project.removeClip(clip.id, ripple: true)
        #expect(project.captions.count == 2)
        #expect(project.captions.first == manual)
        #expect(project.captions.last?.startTime == 0)
    }
}
