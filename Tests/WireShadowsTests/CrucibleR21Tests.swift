import StudioTestSupport
import Foundation
import Testing
@testable import WireShadows

struct CrucibleR21Tests {
    @Test func repairRejectsMalformedPersistedIdentityWithoutReceipt() throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = StoryStore(path: folder.appendingPathComponent("stories.sqlite"))
        let malformed = try store.encode(["id": 42, "desk": "world"] as [String: Any])
        try store.withDB { db in
            _ = try store.run(db, "INSERT INTO stories VALUES (?,?,?)", ["source", malformed, "1"])
        }
        let repair: [String: Any] = [
            "action": "split", "operation_id": "r21", "source_id": "source",
            "expected_revision": 1, "expected_editorial_version": 0,
            "source_urls": ["https://example.org/story"], "reason": "Check stored identity"
        ]
        do {
            _ = try store.repairGroup(repair)
            Issue.record("Repair accepted an invalid identity")
        } catch LibraryFailure.conflict(let reason) {
            #expect(reason.contains("identity"))
        }
        #expect(try store.repairReceipt("r21") == nil)
    }

    @Test func worldMonitorParseBoundsCoverageMetadataAndClampsNegativeLimit() throws {
        let now = Date()
        let millis = Int64(now.timeIntervalSince1970 * 1000) - 60_000
        let items: [[String: Any]] = (0..<200).map { i in
            [
                "link": "https://example.org/story/\(i)",
                "title": "Story \(i)",
                "publisherName": "Wire Test",
                "publishedAt": millis - Int64(i * 1000),
                "snippet": "Summary \(i)",
            ]
        }
        let payload: [String: Any] = [
            "generatedAt": "2026-12-20T18:00:00Z",
            "coverage": [
                "state": "partial",
                "extra": String(repeating: "A", count: 100_000),
            ],
            "categories": [
                "world": ["items": items],
            ],
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        #expect(data.count < 256 * 1024)

        let results = try WorldMonitorClient.parse(data: data, lookback: 24, limit: 200, now: now)
        let articles = results.flatMap(\.articles)
        #expect(articles.count == 200)
        let totalMetadataBytes = articles.reduce(0) { $0 + ($1.extra["metadata"]?.utf8.count ?? 0) }
        #expect(totalMetadataBytes < 512 * 1024, "Expected bounded metadata, got \(totalMetadataBytes) bytes from \(data.count)-byte input")

        print("Wire metadata bytes", totalMetadataBytes, "input", data.count)
        // Negative limit must clamp to 0 rather than crashing with Array.prefix(-1).
        let empty = try WorldMonitorClient.parse(data: data, lookback: 24, limit: -1, now: now)
        #expect(empty.flatMap(\.articles).isEmpty)
    }
}
