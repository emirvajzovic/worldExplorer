import Foundation

public struct LogEntry: Identifiable, Sendable {
    public let id: UUID
    public let level: Level
    public let text: String

    public init(id: UUID = UUID(), level: Level, text: String) {
        self.id = id
        self.level = level
        self.text = text
    }
}

/// Read side of the in-memory log buffer, consumed by the debug screen. Kept
/// separate from `LogProvider` (the write side) so a reader can depend on the
/// buffer without gaining the ability to log.
public protocol LogStore: AnyObject, Sendable {
    var entries: [LogEntry] { get }
    func clear()
}
