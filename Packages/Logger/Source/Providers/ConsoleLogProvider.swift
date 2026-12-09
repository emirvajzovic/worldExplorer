import Foundation
import OSLog

public struct ConsoleLogProvider: LogProvider {
    private let osLogger: os.Logger

    public init(
        subsystem: String = Bundle.main.bundleIdentifier ?? "com.lib.logger",
        category: String = "app"
    ) {
        osLogger = os.Logger(subsystem: subsystem, category: category)
    }

    public func log(_ level: Level, message: String) {
        osLogger.log(level: level.osLogType, "\(message, privacy: .public)")
    }
}

private extension Level {
    var osLogType: OSLogType {
        switch self {
        case .debug: .debug
        case .info: .info
        case .warning: .default
        case .error: .error
        }
    }
}
