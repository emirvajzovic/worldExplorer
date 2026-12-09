/// Waits until the condition holds, for work that a subject starts on its own
/// and a test cannot await directly. Returns whether it came to hold in time.
@MainActor
public func eventually(
    timeout: Duration = .seconds(2),
    _ condition: @MainActor () async -> Bool
) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while clock.now < deadline {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return await condition()
}
