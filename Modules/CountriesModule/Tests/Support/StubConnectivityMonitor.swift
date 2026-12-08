import CountriesDomain

/// Reachability that a test dictates. Everything sent is kept until it is read.
public final class StubConnectivityMonitor: ConnectivityMonitoring, Sendable {
    private let stream: AsyncStream<Bool>
    private let continuation: AsyncStream<Bool>.Continuation

    public init() {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()
        self.stream = stream
        self.continuation = continuation
    }

    public func updates() -> AsyncStream<Bool> {
        stream
    }

    public func send(_ isOnline: Bool) {
        continuation.yield(isOnline)
    }

    public func finish() {
        continuation.finish()
    }
}
