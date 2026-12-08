import CountriesDomain
import Network

/// Reports whether the device has a network path, from the system's path monitor.
public struct NetworkPathConnectivityMonitor: ConnectivityMonitoring {
    public init() {}

    /// The current state first, then the state after every change of the
    /// path — which can be the same as before; leaving out the repeats is the
    /// work of ``ObserveConnectivityUseCase``. The monitor lives as long as
    /// the stream is read.
    public func updates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let task = Task {
                for await path in NWPathMonitor() {
                    continuation.yield(path.status == .satisfied)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
