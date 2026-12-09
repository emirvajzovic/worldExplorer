public protocol ConnectivityMonitoring: Sendable {
    /// Whether the device can reach the network: the current answer first,
    /// then the answer after every change of the connection. An answer may
    /// repeat the one before.
    func updates() -> AsyncStream<Bool>
}
