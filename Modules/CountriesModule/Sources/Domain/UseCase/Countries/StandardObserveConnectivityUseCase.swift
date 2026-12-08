import DI
import Logger

public final class StandardObserveConnectivityUseCase: ObserveConnectivityUseCase, @unchecked Sendable {
    @Injected private var monitor: any ConnectivityMonitoring
    @Injected private var logger: any Logger

    public init() {}

    public func execute() -> AsyncStream<Bool> {
        let updates = monitor.updates()
        return AsyncStream { continuation in
            let task = Task {
                var last: Bool?
                for await isOnline in updates where isOnline != last {
                    last = isOnline
                    logger.log(.debug, "The device is \(isOnline ? "online" : "offline")")
                    continuation.yield(isOnline)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
