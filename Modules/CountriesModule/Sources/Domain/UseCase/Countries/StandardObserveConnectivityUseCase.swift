import DI

public final class StandardObserveConnectivityUseCase: ObserveConnectivityUseCase, @unchecked Sendable {
    @Injected private var monitor: any ConnectivityMonitoring

    public init() {}

    public func execute() -> AsyncStream<Bool> {
        let updates = monitor.updates()
        return AsyncStream { continuation in
            let task = Task {
                var last: Bool?
                for await isOnline in updates where isOnline != last {
                    last = isOnline
                    continuation.yield(isOnline)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
