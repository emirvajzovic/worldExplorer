import Foundation

/// Keeps the most recent log lines in a bounded in-memory buffer so the debug
/// screen can display, filter and share them. Receives the already-formatted
/// line from `StandardLogger` (timestamp, level, file:line, function, message),
/// plus the raw `Level` for filtering. Purely additive — no change to the
/// `Logger`/`LogProvider` protocols.
///
/// `@unchecked Sendable`: the read side (`LogStore.entries`) must stay
/// synchronous for the SwiftUI debug screen, so this can't be an actor. Every
/// access to the mutable `buffer` is instead serialized by `lock`, which upholds
/// the `Sendable` contract manually.
public final class InMemoryLogProvider: LogProvider, LogStore, @unchecked Sendable {
    private let capacity: Int
    private let lock = NSLock()
    private var buffer: [LogEntry] = []

    public init(capacity: Int = 500) {
        self.capacity = max(1, capacity)
    }

    public var entries: [LogEntry] {
        lock.lock()
        defer { lock.unlock() }
        return buffer
    }

    public func log(_ level: Level, message: String) {
        lock.lock()
        defer { lock.unlock() }
        buffer.append(LogEntry(level: level, text: message))
        if buffer.count > capacity {
            buffer.removeFirst(buffer.count - capacity)
        }
    }

    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        buffer.removeAll()
    }
}
