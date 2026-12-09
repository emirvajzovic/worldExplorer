import Foundation

public protocol Logger: Sendable {
    func log(_ level: Level, _ message: String, file: String, function: String, line: Int)
}

public extension Logger {
    func log(_ level: Level,
             _ message: String,
             file: String = #file,
             function: String = #function,
             line: Int = #line)
    {
        log(level, message, file: file, function: function, line: line)
    }
}

public protocol LogProvider: Sendable {
    func log(_ level: Level, message: String)
}
