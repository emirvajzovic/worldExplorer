/// Reports whether the device can reach the network: the current answer
/// first, then each change of it. An answer that repeats the one before is
/// not reported.
public protocol ObserveConnectivityUseCase: Sendable {
    func execute() -> AsyncStream<Bool>
}
