import Foundation

/// In-memory ``Storage`` backed by a dictionary.
///
/// Values live only for the lifetime of the instance; nothing is persisted.
/// Not thread-safe on its own — use it through a ``Cache`` (e.g. ``StandardCache``),
/// which serializes access.
public final class MemoryStorage: Storage {
    private var values: [String: Any] = [:]

    public init() {}

    public func insert(_ value: Any, forKey key: String) {
        values[key] = value
    }

    public func value(forKey key: String) -> Any? {
        return values[key]
    }

    public func removeValue(forKey key: String) {
        values.removeValue(forKey: key)
    }

    public func removeAll() {
        values.removeAll()
    }

    public func isEmpty() -> Bool {
        values.isEmpty
    }
}
