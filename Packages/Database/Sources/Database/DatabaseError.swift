/// A failure of the database itself, as opposed to one thrown by the caller's closure.
public enum DatabaseError: Error, Equatable, Sendable {
    /// The store could not be opened or created. `reason` describes the
    /// underlying error.
    case unavailable(reason: String)
}
