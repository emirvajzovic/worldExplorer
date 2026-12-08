import DI

public final class StandardObserveReconnectionUseCase: ObserveReconnectionUseCase, @unchecked Sendable {
    @Injected private var monitor: any ConnectivityMonitoring

    public init() {}

    public func execute() -> AsyncStream<Void> {
        let updates = monitor.updates()
        return AsyncStream { continuation in
            let task = Task {
                var wasOffline = false
                for await isOnline in updates {
                    if isOnline, wasOffline {
                        continuation.yield()
                    }
                    wasOffline = !isOnline
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
