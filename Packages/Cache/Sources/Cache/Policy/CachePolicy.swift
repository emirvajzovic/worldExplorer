import Foundation

/// An expiration strategy for cached values.
///
/// A ``Cache`` consults its policy on every read: if the policy reports a key as
/// expired, the read returns `nil` even though the value may still be in storage.
/// Like ``Storage``, a policy is owned and serialized by the cache, so it need not
/// be thread-safe on its own.
///
/// - SeeAlso: ``TTLPolicy`` (time-to-live) and ``TTIPolicy`` (time-to-idle).
public protocol CachePolicy {
    typealias Key = AnyHashable

    /// Called when a value is inserted for `key`, so the policy can start tracking it.
    func itemInserted(forKey key: Key)

    /// Whether the value for `key` should be treated as expired.
    func isItemExpired(forKey key: Key, entryDate: Date) -> Bool

    /// Stop tracking `key` (its value was removed).
    func removeItem(forKey key: Key)

    /// Stop tracking every key.
    func removeAll()
}
