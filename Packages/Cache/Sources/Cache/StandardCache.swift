import Foundation

/// The default ``Cache`` implementation, backed by a Swift `actor`.
///
/// Actor isolation replaces the manual `DispatchQueue` synchronization the cache
/// used before: `storage` and `policy` are actor-isolated state, so concurrent
/// reads and writes from any number of tasks are serialized automatically —
/// no barriers, no data races, and full participation in Swift 6 strict
/// concurrency checking.
///
/// The storage backend and expiration policy are injected, and are transferred
/// into the actor (`sending`) so they become exclusively owned by it:
///
/// ```swift
/// let cache = StandardCache(
///     storage: FileStorage(storageDirectory: .cache),
///     policy: TTLPolicy(ttl: 300)
/// )
/// await cache.insert(user, forKey: "current-user")
/// let user: User? = await cache.value(forKey: "current-user")
/// ```
public actor StandardCache: Cache {
    private let storage: any Storage
    private let policy: (any CachePolicy)?

    /// Create a cache.
    ///
    /// - Parameters:
    ///   - storage: Where values are kept. Defaults to an in-memory store.
    ///   - policy: Optional expiration policy. When `nil`, values never expire.
    public init(
        storage: sending any Storage = MemoryStorage(),
        policy: sending (any CachePolicy)? = nil
    ) {
        self.storage = storage
        self.policy = policy
    }

    public func insert(_ value: any Sendable, forKey key: String) {
        storage.insert(value, forKey: key)
        policy?.itemInserted(forKey: key)
    }

    public func value<Value: Sendable>(forKey key: String) -> Value? {
        guard let storedValue = storage.value(forKey: key) else { return nil }

        if let policy, policy.isItemExpired(forKey: key, entryDate: Date()) {
            return nil
        }

        return storedValue as? Value
    }

    public func isEmpty() -> Bool {
        storage.isEmpty()
    }

    public func removeValue(forKey key: String) {
        storage.removeValue(forKey: key)
        policy?.removeItem(forKey: key)
    }

    public func removeAll() {
        storage.removeAll()
        policy?.removeAll()
    }
}
