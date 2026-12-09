import Foundation

/// A type-safe, concurrency-safe key/value store.
///
/// Every operation is `async`: conforming types serialize their state behind an
/// `actor` (or another isolation mechanism), so a single `Cache` instance can be
/// shared freely across tasks without external locking. Because values cross an
/// isolation boundary they must be `Sendable`; retrieval is generic so the caller
/// gets its concrete type back without an unchecked cast.
///
/// - SeeAlso: ``StandardCache`` for the default implementation, ``Storage`` for
///   where values live, and ``CachePolicy`` for expiration.
public protocol Cache: Sendable {
    /// Insert `value` under `key`, replacing any existing value for that key.
    func insert(_ value: any Sendable, forKey key: String) async

    /// Return the value stored under `key`, or `nil` if it is missing, has
    /// expired per the cache's policy, or is not of the requested type.
    func value<Value: Sendable>(forKey key: String) async -> Value?

    /// `true` when the cache currently holds no values.
    func isEmpty() async -> Bool

    /// Remove the value stored under `key`, if any.
    func removeValue(forKey key: String) async

    /// Remove every value from the cache.
    func removeAll() async
}
