/// FaultProxy serializes these transitions with its lock. Each pump owns one
/// outstanding use of both descriptors. Only the second return authorizes close.
struct FaultProxyOwnership {
    struct Pair: Hashable, Sendable {
        fileprivate let serial: UInt64
        let client: Int32
        let upstream: Int32
    }
    enum Retirement: Equatable { case eof, reset }

    private struct Entry {
        var publisher = true
        var receiver = true
        var ending: Retirement?
    }

    private(set) var epoch: UInt64 = 0
    private var serial: UInt64 = 0
    private var entries: [Pair: Entry] = [:]
    private var leased: Set<Int32> = []

    mutating func register(client: Int32, upstream: Int32, ticket: UInt64) -> Pair? {
        guard ticket == epoch, client >= 0, upstream >= 0, client != upstream,
              !leased.contains(client), !leased.contains(upstream) else { return nil }
        serial += 1
        let pair = Pair(serial: serial, client: client, upstream: upstream)
        entries[pair] = Entry()
        leased.insert(client)
        leased.insert(upstream)
        return pair
    }

    func active(_ pair: Pair, publishing: Bool) -> Bool {
        guard let entry = entries[pair], entry.ending == nil else { return false }
        return publishing ? entry.publisher : entry.receiver
    }

    /// Returned numbers are for accounting only. Invalidate pending handshakes too.
    mutating func reset() -> [Int32] {
        epoch += 1
        var affected: [Int32] = []
        for pair in Array(entries.keys) {
            guard var entry = entries[pair], entry.ending == nil else { continue }
            entry.ending = .reset
            entries[pair] = entry
            affected.append(pair.client)
            affected.append(pair.upstream)
        }
        return affected
    }

    mutating func finish(_ pair: Pair, publishing: Bool) -> Retirement? {
        guard var entry = entries[pair], (publishing ? entry.publisher : entry.receiver) else { return nil }
        if publishing { entry.publisher = false } else { entry.receiver = false }
        if entry.ending == nil { entry.ending = .eof }
        if entry.publisher || entry.receiver {
            entries[pair] = entry
            return nil
        }
        entries.removeValue(forKey: pair)
        leased.remove(pair.client)
        leased.remove(pair.upstream)
        return entry.ending
    }
}
