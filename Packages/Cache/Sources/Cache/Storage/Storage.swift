import Foundation

/// A backing store for cached values.
///
/// `Storage` is the "where" of the cache — memory, disk, or a test double. It is
/// deliberately un-synchronized: a ``Cache`` owns its storage and serializes all
/// access (``StandardCache`` does so via actor isolation), so implementations can
/// be simple, non-thread-safe value holders.
public protocol Storage {
    /// Insert a value into storage under `key`, replacing any existing value.
    func insert(_ value: Any, forKey key: String)

    /// Retrieve the raw value stored under `key` (the caller casts to a concrete type).
    func value(forKey key: String) -> Any?

    /// Remove the value stored under `key`, if any.
    func removeValue(forKey key: String)

    /// Remove every value.
    func removeAll()

    /// `true` when the store holds no values.
    func isEmpty() -> Bool
}
