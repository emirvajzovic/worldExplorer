import Foundation
import LoggerMocks
import Testing
@testable import Logger

struct StandardLoggerTests {

    private let provider = LogProviderMock()

    // MARK: - Level filtering

    @Test("With a debug threshold, every level reaches the providers.")
    func whenThresholdIsDebug_shouldLogAllLevels() {
        let sut = StandardLogger(providers: [provider], minimumLevel: .debug)

        for level in Level.allCases {
            sut.log(level, "message")
        }

        let received = provider.logLevelLevelMessageStringVoidReceivedInvocations.map(\.level)
        #expect(received == [.debug, .info, .warning, .error])
    }

    @Test("With an info threshold, debug is filtered and error still logs.")
    func whenThresholdIsInfo_shouldFilterDebugButKeepError() {
        let sut = StandardLogger(providers: [provider], minimumLevel: .info)

        sut.log(.debug, "dropped")
        sut.log(.error, "kept")

        let received = provider.logLevelLevelMessageStringVoidReceivedInvocations.map(\.level)
        #expect(received == [.error])
    }

    @Test("With an error threshold, only error logs.")
    func whenThresholdIsError_shouldLogOnlyError() {
        let sut = StandardLogger(providers: [provider], minimumLevel: .error)

        for level in Level.allCases {
            sut.log(level, "message")
        }

        let received = provider.logLevelLevelMessageStringVoidReceivedInvocations.map(\.level)
        #expect(received == [.error])
    }

    @Test("The threshold defaults to debug, so every level reaches the providers.")
    func whenNoThresholdGiven_shouldDefaultToDebug() {
        let sut = StandardLogger(providers: [provider])

        for level in Level.allCases {
            sut.log(level, "message")
        }

        #expect(provider.logLevelLevelMessageStringVoidCallsCount == Level.allCases.count)
    }

    // MARK: - Formatting and fan-out

    @Test("The formatted message contains level, file, line and the original text.")
    func whenLogged_shouldFormatMessage() {
        let sut = StandardLogger(providers: [provider])

        sut.log(.warning, "something happened", file: "/tmp/SomeFile.swift", function: "doWork()", line: 42)

        let message = provider.logLevelLevelMessageStringVoidReceivedArguments?.message ?? ""
        #expect(message.contains("[WARNING]"))
        #expect(message.contains("[SomeFile.swift:42]"))
        #expect(message.contains("doWork()"))
        #expect(message.hasSuffix("- something happened"))
    }

    @Test("Every provider receives every log message.")
    func whenMultipleProviders_shouldFanOut() {
        let second = LogProviderMock()
        let sut = StandardLogger(providers: [provider, second])

        sut.log(.info, "broadcast")

        #expect(provider.logLevelLevelMessageStringVoidCallsCount == 1)
        #expect(second.logLevelLevelMessageStringVoidCallsCount == 1)
    }
}
