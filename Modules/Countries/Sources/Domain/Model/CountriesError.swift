/// Why countries could not be fetched.
public struct CountriesError: Error, Equatable, Sendable {
    public enum Reason: Equatable, Sendable {
        /// The device could not reach the server.
        case offline
        /// The server did not accept the API key.
        case unauthorized
        /// The server answered with a failure.
        case server
        /// The server answered with something that is not a list of countries.
        case invalidResponse
    }

    public let reason: Reason
    /// The technical side of the failure, for the small print of an error
    /// screen: a status code, or the system's own description of a connection
    /// error. Not written by the app, and not translated by it.
    public let detail: String

    public init(reason: Reason, detail: String) {
        self.reason = reason
        self.detail = detail
    }

    /// A failure of a kind nothing in the app expects.
    public static func unexpected(_ error: any Error) -> CountriesError {
        CountriesError(reason: .invalidResponse, detail: String(describing: error))
    }
}
