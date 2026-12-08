import CountriesDomain
import Network

/// Reports whether the device has a network path, from the system's path monitor.
public struct NetworkPathConnectivityMonitor: ConnectivityMonitoring {
    public init() {}

    /// The current state first, then every change of it. The monitor lives as
    /// long as the stream is read.
    public func updates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let task = Task {
                var last: Bool?
                for await path in NWPathMonitor() {
                    let isOnline = path.status == .satisfied
                    guard isOnline != last else { continue }
                    last = isOnline
                    continuation.yield(isOnline)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
