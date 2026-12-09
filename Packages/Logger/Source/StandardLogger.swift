import Foundation

public final class StandardLogger: Logger {
    /// Messages below this severity are dropped before formatting. Fixed at
    /// construction so the logger holds only immutable state and is safe to
    /// share across concurrency domains — no global mutable `logLevel` to race on.
    private let minimumLevel: Level
    private let providers: [LogProvider]

    public init(providers: [LogProvider], minimumLevel: Level = .debug) {
        self.providers = providers
        self.minimumLevel = minimumLevel
    }

    public func log(
        _ level: Level,
        _ message: String,
        file: String = #file,
        function: String = #function,
        line: Int = #line
    ) {
        guard level.severity >= minimumLevel.severity else { return }

        let timestamp = Date().ISO8601Format()
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let logMessage = "[\(timestamp)] [\(level.rawValue.uppercased())] [\(fileName):\(line)] \(function) - \(message)"

        providers.forEach { $0.log(level, message: logMessage) }
    }
}
