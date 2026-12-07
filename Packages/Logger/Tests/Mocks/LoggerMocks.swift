// swiftlint:disable line_length
// swiftlint:disable variable_name

import Foundation
#if os(iOS) || os(tvOS) || os(watchOS)
import UIKit
#elseif os(OSX)
import AppKit
#endif

import Foundation
import Logger

























public class LogProviderMock: LogProvider {

    public init() {}



    //MARK: - log

    public var logLevelLevelMessageStringVoidCallsCount = 0
    public var logLevelLevelMessageStringVoidCalled: Bool {
        return logLevelLevelMessageStringVoidCallsCount > 0
    }
    public var logLevelLevelMessageStringVoidReceivedArguments: (level: Level, message: String)?
    public var logLevelLevelMessageStringVoidReceivedInvocations: [(level: Level, message: String)] = []
    public var logLevelLevelMessageStringVoidClosure: ((Level, String) -> Void)?

    public func log(_ level: Level, message: String) {
        logLevelLevelMessageStringVoidCallsCount += 1
        logLevelLevelMessageStringVoidReceivedArguments = (level: level, message: message)
        logLevelLevelMessageStringVoidReceivedInvocations.append((level: level, message: message))
        logLevelLevelMessageStringVoidClosure?(level, message)
    }


}
public class LoggerMock: Logger {

    public init() {}



    //MARK: - log

    public var logLevelLevelMessageStringFileStringFunctionStringLineIntVoidCallsCount = 0
    public var logLevelLevelMessageStringFileStringFunctionStringLineIntVoidCalled: Bool {
        return logLevelLevelMessageStringFileStringFunctionStringLineIntVoidCallsCount > 0
    }
    public var logLevelLevelMessageStringFileStringFunctionStringLineIntVoidReceivedArguments: (level: Level, message: String, file: String, function: String, line: Int)?
    public var logLevelLevelMessageStringFileStringFunctionStringLineIntVoidReceivedInvocations: [(level: Level, message: String, file: String, function: String, line: Int)] = []
    public var logLevelLevelMessageStringFileStringFunctionStringLineIntVoidClosure: ((Level, String, String, String, Int) -> Void)?

    public func log(_ level: Level, _ message: String, file: String, function: String, line: Int) {
        logLevelLevelMessageStringFileStringFunctionStringLineIntVoidCallsCount += 1
        logLevelLevelMessageStringFileStringFunctionStringLineIntVoidReceivedArguments = (level: level, message: message, file: file, function: function, line: line)
        logLevelLevelMessageStringFileStringFunctionStringLineIntVoidReceivedInvocations.append((level: level, message: message, file: file, function: function, line: line))
        logLevelLevelMessageStringFileStringFunctionStringLineIntVoidClosure?(level, message, file, function, line)
    }


}
