import Foundation
import os
import StudioKit
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor private final class Speech {
    var said: [String] = []
}

private final class SleepCount: Sendable {
    let counts = OSAllocatedUnfairLock(initialState: (begun: 0, ended: 0))
    var begun: Int { counts.withLock { $0.begun } }
    var ended: Int { counts.withLock { $0.ended } }
    var system: IdleSleepAssertion.System {
        .init(begin: { _ in self.counts.withLock { $0.begun += 1 }; return NSObject() },
              end: { _ in self.counts.withLock { $0.ended += 1 } })
    }
}

/// SS-010 and SS-050: what happens around a job that starts, finishes, fails or is cut off.
@MainActor @Suite("Import jobs", .serialized)
struct ImportJobTests {
    private func model(_ speech: Speech = Speech(), _ sleep: SleepCount = SleepCount(), engine: EngineClient? = nil) -> AppModel {
        AppModel(engine: engine, announcer: StudioAnnouncer { speech.said.append($0) }, sleep: sleep.system)
    }

    private func start(_ model: AppModel, _ kind: String, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.started", task: id, data: ["kind": .string(kind)]))
    }

    private func event(_ model: AppModel, _ data: JSONValue, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.event", task: id, data: data))
    }

    private func finish(_ model: AppModel, _ kind: String, _ status: String, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.finished", task: id, data: ["kind": .string(kind), "status": .string(status)]))
    }

    // MARK: SS-010

    @Test(arguments: ["run", "quick_download"])
    func eachDownloadIsAnnouncedOnceAndProgressNever(_ kind: String) async {
        let speech = Speech(), model = model(speech)
        model.loadFixture(jobs: Fixtures.jobs)
        start(model, kind)
        event(model, ["type": "job", "job_id": "a2", "status": "running"])
        for percent in 0..<100 { event(model, ["type": "progress", "job_id": "a2", "percent": .number(Double(percent))]) }
        event(model, ["type": "phase", "job_id": "a2", "phase": "Checking"])
        #expect(speech.said.isEmpty)
        event(model, ["type": "job", "job_id": "a2", "status": "completed"])
        #expect(speech.said == ["Downloaded Ferry Schedule Briefing."])
        event(model, ["type": "job", "job_id": "a4", "status": "failed", "error": "The server did not answer."])
        finish(model, kind, "partial")
        #expect(speech.said == ["Downloaded Ferry Schedule Briefing.", "Old Press Conference was not downloaded. The server did not answer."])
        await model.shutdown()
    }

    @Test(arguments: ["relink", "import_bundles", "export_collection", "export_excerpts", "transcribe", "correct_transcript", "doctor"])
    func otherJobsAnnounceOneResult(_ kind: String) async {
        for status in ["completed", "failed", "partial"] {
            let speech = Speech(), model = model(speech)
            start(model, kind)
            event(model, ["type": "phase", "phase": "Working"])
            if status == "failed" { event(model, ["type": "error", "message": "The disk is full."]) }
            finish(model, kind, status)
            #expect(speech.said.count == 1, "\(kind) \(status): \(speech.said)")
            #expect(speech.said.first?.contains(status == "failed" ? "The disk is full." : "finished") == true)
            await model.shutdown()
        }
    }

    @Test func clipsAndChecksThatPostTheirOwnResultAreNotAnnouncedTwice() async {
        let speech = Speech(), model = model(speech)
        start(model, "clip")
        finish(model, "clip", "completed")
        model.post(.success, "Clip saved to your library.")
        start(model, "verify", "t2")
        event(model, ["type": "verification", "job_id": "b1", "ok": false, "errors": ["The checksum changed."]], "t2")
        finish(model, "verify", "failed", "t2")
        #expect(speech.said == ["Clip saved to your library.", "A library item failed verification. The checksum changed."])
        await model.shutdown()
    }

    @Test func inspectionAnnouncesWhatItFound() async {
        let speech = Speech(), model = model(speech)
        start(model, "inspect")
        event(model, ["type": "candidate", "candidate": ["ref": "c1", "title": "One", "url": "https://example.org/1"]])
        event(model, ["type": "discovery_error", "url": "https://example.org/2", "message": "Not found."])
        finish(model, "inspect", "partial")
        #expect(speech.said == ["Found 1 item. 1 address couldn’t be read."])
        await model.shutdown()
    }

    @Test func stoppingAJobIsSilent() async {
        let speech = Speech(), model = model(speech)
        for kind in ["run", "quick_download", "inspect", "relink"] {
            start(model, kind)
            finish(model, kind, "cancelled")
        }
        #expect(speech.said.isEmpty)
        await model.shutdown()
    }

    // MARK: SS-050

    enum Ending: CaseIterable, Sendable { case finished, failed, cancelled, restarting, unavailable, stopped, quit }

    @Test(arguments: ["run", "quick_download"], Ending.allCases)
    func downloadsKeepTheMacAwakeUntilTheyEnd(_ kind: String, _ ending: Ending) async {
        let sleep = SleepCount(), model = model(Speech(), sleep)
        start(model, kind)
        #expect(sleep.begun == 1 && sleep.ended == 0)
        switch ending {
        case .finished: finish(model, kind, "completed")
        case .failed: finish(model, kind, "failed")
        case .cancelled: finish(model, kind, "cancelled")
        case .restarting: model.handle(.state(.restarting(attempt: 1, after: 0.1)))
        case .unavailable: model.handle(.state(.failed("gone")))
        case .stopped: model.handle(.state(.stopped))
        case .quit: await model.shutdown()
        }
        #expect(sleep.begun == 1 && sleep.ended == 1)
        await model.shutdown()
        #expect(sleep.begun == 1 && sleep.ended == 1)
    }

    @Test func otherJobsDoNotKeepTheMacAwake() async {
        let sleep = SleepCount(), model = model(Speech(), sleep)
        start(model, "inspect")
        finish(model, "inspect", "completed")
        #expect(sleep.begun == 0)
        await model.shutdown()
    }

    /// The real engine, with an address on this Mac where nothing listens.
    @Test func realDownloadsReleaseTheMacAndAnnounceTheFailure() async throws {
        let home = try LibraryRestoreTests.Home(), restores = LibraryRestoreTests()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "absent.mp4", site: "http://127.0.0.1:9/")
        let speech = Speech(), sleep = SleepCount()
        let model = model(speech, sleep, engine: home.client())
        await model.start()
        #expect(await restores.settle { model.jobs.count == 1 })
        await model.runQueue()
        #expect(await restores.settle { sleep.ended == 1 && model.queueTask == nil })
        #expect(sleep.begun == 1)
        #expect(speech.said.count == 1 && speech.said.first?.hasPrefix("absent.mp4 was not downloaded.") == true, "\(speech.said)")
        await model.shutdown()
        #expect(sleep.begun == 1 && sleep.ended == 1)
    }
}
