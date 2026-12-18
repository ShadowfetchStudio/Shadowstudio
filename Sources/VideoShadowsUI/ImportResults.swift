import Foundation
import VideoShadowsCore

/// The bridge can finish a job before it returns its ID. Hold early events only
/// until the pending starts resolve, then retain just the results with a caller.
@MainActor final class ImportResults {
    typealias Outcome = (status: String, result: JSONValue?)
    private struct Entry {
        var expected = false
        var status: String?
        var result: JSONValue?
        var waiter: CheckedContinuation<Outcome, Never>?
        var ticket: UUID?
    }
    private var entries: [String: Entry] = [:]
    private var starting = 0
    private(set) var generation = 0
    var count: Int { entries.count }

    func begin() -> Int {
        starting += 1
        return generation
    }

    func end() {
        starting -= 1
        if starting == 0 { entries = entries.filter { $0.value.expected } }
    }

    func register(_ id: String, awaiting: Bool) -> String? {
        if awaiting { entries[id, default: Entry()].expected = true }
        return entries[id]?.status
    }

    func store(_ result: JSONValue, for id: String) {
        guard starting > 0 || entries[id] != nil else { return }
        entries[id, default: Entry()].result = result
    }

    func finish(_ id: String, status: String) {
        if let waiter = entries[id]?.waiter {
            let result = entries.removeValue(forKey: id)?.result
            waiter.resume(returning: (status, result))
        } else if starting > 0 || entries[id] != nil {
            entries[id, default: Entry()].status = status
        }
    }

    func wait(_ id: String) async -> Outcome {
        let ticket = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { done in
                guard var entry = entries[id], entry.expected, entry.waiter == nil else {
                    return done.resume(returning: ("failed", nil))
                }
                if Task.isCancelled || entry.status != nil {
                    entries[id] = nil
                    return done.resume(returning: (entry.status ?? "cancelled", entry.result))
                }
                entry.ticket = ticket
                entry.waiter = done
                entries[id] = entry
            }
        } onCancel: {
            Task { @MainActor in
                guard self.entries[id]?.ticket == ticket else { return }
                self.entries.removeValue(forKey: id)?.waiter?.resume(returning: ("cancelled", nil))
            }
        }
    }

    func interrupt(_ status: String) {
        generation += 1
        for entry in entries.values { entry.waiter?.resume(returning: (status, nil)) }
        entries.removeAll()
    }
}
