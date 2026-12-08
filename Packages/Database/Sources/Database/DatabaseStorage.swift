/// Where a database keeps its data.
public enum DatabaseStorage: Sendable, Equatable {
    /// A file named after `name` in the app's Application Support directory.
    /// It survives a relaunch.
    case disk(name: String)
    /// Nothing is written to disk; the data lives as long as the provider.
    /// Meant for tests and previews.
    case memory
}
