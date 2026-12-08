public protocol ConnectivityMonitoring: Sendable {
    /// Whether the device can reach the network: the current answer first,
    /// then every change.
    func updates() -> AsyncStream<Bool>
}
