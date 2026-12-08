/// Reports each time the connection returns: one element whenever the device
/// goes from offline to online. Being online from the start is not a return,
/// and going offline reports nothing.
public protocol ObserveReconnectionUseCase: Sendable {
    func execute() -> AsyncStream<Void>
}
