import Foundation

/// Time-to-live expiration: a value expires a fixed interval after it is inserted,
/// regardless of how often it is read.
public class TTLPolicy: CachePolicy {
    // Time-to-live in seconds
    private let ttl: TimeInterval
    private var timestamps: [Key: Date] = [:]

    public init(ttl: TimeInterval = 3600) {
        self.ttl = ttl
    }

    public func itemInserted(forKey key: Key) {
        timestamps[key] = Date()
    }

    public func isItemExpired(forKey key: Key, entryDate _: Date) -> Bool {
        guard let timestamp = timestamps[key] else { return true }
        return Date().timeIntervalSince(timestamp) > ttl
    }

    public func removeItem(forKey key: Key) {
        timestamps[key] = nil
    }

    public func removeAll() {
        timestamps.removeAll()
    }
}
