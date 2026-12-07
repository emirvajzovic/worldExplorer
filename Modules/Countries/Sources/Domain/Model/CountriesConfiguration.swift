/// What the app tells the feature about the way it is running.
public struct CountriesConfiguration: Equatable, Sendable {
    /// The app runs on the API's demo key. Shown as a notice; changes no behaviour.
    public let isDemoMode: Bool
    /// The pause after the last keystroke before a search is sent.
    public let searchDebounce: Duration

    public init(isDemoMode: Bool, searchDebounce: Duration = .milliseconds(400)) {
        self.isDemoMode = isDemoMode
        self.searchDebounce = searchDebounce
    }
}
