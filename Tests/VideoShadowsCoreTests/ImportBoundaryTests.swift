import Foundation
import Testing
@testable import VideoShadowsCore

@Suite(.serialized) struct ImportBoundaryTests {
    @Test func oversizedRecordCannotDeliverItsTailAsAnotherMessage() {
        for cut in [0, 1, 8, 9, 11, 12] {
            let input = Data("xxxxxxxxx{}\nok\n12345678\n".utf8)
            let s = LineSplitter(limit: 8)
            let lines = s.append(input.prefix(cut)) + s.append(input.dropFirst(cut))
            #expect(lines.map { String(decoding: $0, as: UTF8.self) } == ["ok", "12345678"])
        }
    }

    @Test func progressBurstsPreserveTheEarlierCompletion() async {
        let client = Repo.fakeClient()
        let result = Data(#"{"v":1,"event":"task.finished","task":"saved","data":{"status":"done"}}"#.utf8)
        let progress = Data(#"{"v":1,"event":"task.event","task":"busy","data":{"type":"progress","job_id":"other","percent":40}}"#.utf8)
        await client.handle(line: result)
        for _ in 0..<5_000 { await client.handle(line: progress) }
        await client.shutdown()
        var done = 0, samples = 0
        for await message in client.messages {
            guard case .event(let event) = message else { continue }
            if event.name == "task.finished" && event.task == "saved" { done += 1 }
            if event.type == "progress" { samples += 1 }
        }
        #expect(done == 1)
        #expect(samples > 0)
        print("Delivery retained", done, "completions and", samples, "progress samples")
    }

    @Test func onlyAdjacentProgressForTheSameJobCanBeReplaced() async {
        let client = Repo.fakeClient()
        for (job, percent) in [("a", 5), ("a", 12), ("b", 25), ("b", 50), ("a", 75)] {
            let line = #"{"v":1,"event":"task.event","task":"queue","data":{"type":"progress","job_id":"\#(job)","percent":\#(percent)}}"#
            await client.handle(line: Data(line.utf8))
        }
        await client.shutdown()
        var received = [Int]()
        for await message in client.messages {
            if case .event(let event) = message, let percent = event.data["percent"]?.int { received.append(percent) }
        }
        #expect(received == [12, 50, 75])
    }

    private func burst(_ client: EngineClient, count: Int, size: Int = 0) async throws -> Task<JSONValue, Error> {
        try await client.start()
        let work = Task { try await client.request("burst", ["count": .number(Double(count)), "size": .number(Double(size))]) }
        let limit = ContinuousClock.now + .seconds(5)
        while !(await client.waitingForConsumer), ContinuousClock.now < limit {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await client.waitingForConsumer)
        return work
    }

    @Test(arguments: [false, true])
    func stalledListenerRecoversAllCompletions(large: Bool) async throws {
        let client = Repo.fakeClient()
        let count = large ? 128 : 12_000
        let work = try await burst(client, count: count, size: large ? 98_304 : 0)
        let consumer = Task {
            var ids = [Int]()
            for await message in client.messages {
                if case .event(let event) = message, event.name == "task.finished", let task = event.task,
                   let number = Int(task) { ids.append(number) }
            }
            return ids
        }
        let result = await work.result
        await client.shutdown()
        #expect(try result.get().int == count)
        let ids = await consumer.value
        #expect(ids.count == count)
        #expect(ids.elementsEqual(0..<count))
    }

    @Test func shutdownInterruptsBackpressure() async throws {
        let client = Repo.fakeClient()
        let work = try await burst(client, count: 12_000)
        let pid = try #require(await client.processIdentifier)
        let began = ContinuousClock.now
        await client.shutdown()
        #expect(began.duration(to: .now) < .seconds(5))
        #expect(!isAlive(pid))
        #expect(!(await client.waitingForConsumer))
        if case .success = await work.result { Issue.record("A cancelled flood was acknowledged") }
    }

    @Test func brokenInputCannotLeaveADeadConnectionRunning() async throws {
        let client = Repo.fakeClient(restartDelays: [], requestTimeout: 3)
        let _: JSONValue = try await client.request("close_input")
        let pid = try #require(await client.processIdentifier)
        do {
            _ = try await client.request("ping")
            Issue.record("A closed input accepted a write")
        } catch {
            #expect(error as? EngineError == .exited)
        }
        let deadline = ContinuousClock.now + .seconds(3)
        while await client.state.isRunning, .now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        #expect(!(await client.state.isRunning))
        #expect(!isAlive(pid))
        await client.shutdown()
    }
}
