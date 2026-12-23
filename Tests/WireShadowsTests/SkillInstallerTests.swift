import Foundation
import StudioTestSupport
import Testing
@testable import WireShadows

/// SS-100. The skill tells the agents on this Mac which app to ask for news and where its token is.
/// A test copy must not point them at itself.
struct SkillInstallerTests {
    @Test func onlyTheShippedAppInstallsAgentSkills() {
        let home = URL(filePath: "/Users/someone", directoryHint: .isDirectory)
        #expect(SkillInstaller.folders(home: home, app: "studio.shadowfetch.shadowstudio").map(\.path)
            == ["/Users/someone/.hermes/skills/wireshadows", "/Users/someone/.agents/skills/wireshadows"])
        for other in [nil, "", "studio.shadowfetch.shadowstudio.test", "studio.shadowfetch.shadowstudio2", "com.example.made-up"] {
            #expect(SkillInstaller.folders(home: home, app: other).isEmpty, "\(other ?? "none")")
        }
        #expect(SkillInstaller.install("made up", in: [], overwrite: true).contains("test copy"))
    }

    @Test func installKeepsAnExistingSkillAndUpdateReplacesIt() throws {
        let home = StudioTestSpace.root.appending(path: "skills-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: home) }
        let folders = SkillInstaller.folders(home: home, app: "studio.shadowfetch.shadowstudio")
        func saved() throws -> [String] {
            try folders.map { try String(contentsOf: $0.appending(path: "SKILL.md"), encoding: .utf8) }
        }
        #expect(SkillInstaller.install("one", in: folders, overwrite: false) == "Agent skills: 2 installed, 0 existing files preserved, 0 failed.")
        #expect(SkillInstaller.install("two", in: folders, overwrite: false) == "Agent skills: 0 installed, 2 existing files preserved, 0 failed.")
        #expect(try saved() == ["one", "one"])
        #expect(SkillInstaller.install("two", in: folders, overwrite: true) == "Agent skills: 2 updated, 0 existing files preserved, 0 failed.")
        #expect(try saved() == ["two", "two"])
    }
}
