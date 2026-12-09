import Foundation

/// Time-to-idle expiration: a value expires a fixed interval after it was last
/// tracked as active. (The cache marks a value active when it is inserted.)
public class TTIPolicy: CachePolicy {
    // Time-to-idle in seconds
    private let tti: TimeInterval
    private var accessTimestamps: [Key: Date] = [:]

    public init(tti: TimeInterval = 3600) {
        self.tti = tti
    }

    public func itemInserted(forKey key: Key) {
        accessTimestamps[key] = Date()
    }

    public func isItemExpired(forKey key: Key, entryDate _: Date) -> Bool {
        guard let lastAccess = accessTimestamps[key] else { return true }
        return Date().timeIntervalSince(lastAccess) > tti
    }

    public func removeItem(forKey key: Key) {
        accessTimestamps[key] = nil
    }

    public func removeAll() {
        accessTimestamps.removeAll()
    }
}
