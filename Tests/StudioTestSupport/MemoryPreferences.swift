import Foundation

extension StudioTestSpace {
    /// A fresh domain for each test, independent of the app's preferences.
    package static func makeDefaults() -> UserDefaults { EphemeralUserDefaults() }
}

private final class EphemeralUserDefaults: UserDefaults, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: Any] = [:]

    init() { super.init(suiteName: nil)! }

    override func object(forKey defaultName: String) -> Any? {
        lock.withLock { storage[defaultName] }
    }

    override func set(_ value: Any?, forKey defaultName: String) {
        lock.withLock {
            if let value { storage[defaultName] = value }
            else { _ = storage.removeValue(forKey: defaultName) }
        }
    }

    override func removeObject(forKey defaultName: String) {
        lock.withLock { _ = storage.removeValue(forKey: defaultName) }
    }

    override func set(_ value: Bool, forKey defaultName: String) { set(NSNumber(value: value), forKey: defaultName) }
    override func set(_ value: Int, forKey defaultName: String) { set(NSNumber(value: value), forKey: defaultName) }
    override func set(_ value: Float, forKey defaultName: String) { set(NSNumber(value: value), forKey: defaultName) }
    override func set(_ value: Double, forKey defaultName: String) { set(NSNumber(value: value), forKey: defaultName) }
    override func set(_ url: URL?, forKey defaultName: String) { set(url?.absoluteString, forKey: defaultName) }

    override func bool(forKey defaultName: String) -> Bool {
        if let n = object(forKey: defaultName) as? NSNumber { return n.boolValue }
        if let s = object(forKey: defaultName) as? String { return NSString(string: s).boolValue }
        return false
    }

    override func integer(forKey defaultName: String) -> Int {
        if let n = object(forKey: defaultName) as? NSNumber { return n.intValue }
        if let s = object(forKey: defaultName) as? String { return Int(s) ?? 0 }
        return 0
    }

    override func float(forKey defaultName: String) -> Float {
        if let n = object(forKey: defaultName) as? NSNumber { return n.floatValue }
        if let s = object(forKey: defaultName) as? String { return Float(s) ?? 0 }
        return 0
    }

    override func double(forKey defaultName: String) -> Double {
        if let n = object(forKey: defaultName) as? NSNumber { return n.doubleValue }
        if let s = object(forKey: defaultName) as? String { return Double(s) ?? 0 }
        return 0
    }

    override func string(forKey defaultName: String) -> String? {
        if let s = object(forKey: defaultName) as? String { return s }
        if let n = object(forKey: defaultName) as? NSNumber { return n.stringValue }
        return nil
    }

    override func data(forKey defaultName: String) -> Data? { object(forKey: defaultName) as? Data }
    override func array(forKey defaultName: String) -> [Any]? { object(forKey: defaultName) as? [Any] }
    override func stringArray(forKey defaultName: String) -> [String]? { object(forKey: defaultName) as? [String] }
    override func dictionary(forKey defaultName: String) -> [String: Any]? { object(forKey: defaultName) as? [String: Any] }
    override func dictionaryRepresentation() -> [String: Any] { lock.withLock { storage } }
    override func persistentDomain(forName domainName: String) -> [String: Any]? { lock.withLock { storage } }
    override func removePersistentDomain(forName domainName: String) { lock.withLock { storage.removeAll() } }
}
