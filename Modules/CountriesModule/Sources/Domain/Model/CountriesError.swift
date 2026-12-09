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
        /// The server has no country with the code that was asked for.
        case notFound
    }

    public let reason: Reason
    /// The technical side of the failure, for the small print of an error
    /// screen: a status code, the system's own description of a connection
    /// error, or what was wrong with an answer. Not translated by the app.
    public let detail: String

    public init(reason: Reason, detail: String) {
        self.reason = reason
        self.detail = detail
    }

    /// The error itself when it is a ``CountriesError``; otherwise a failure
    /// of a kind nothing in the app expects.
    public init(_ error: any Error) {
        self = (error as? CountriesError) ?? .unexpected(error)
    }

    /// A failure of a kind nothing in the app expects.
    public static func unexpected(_ error: any Error) -> CountriesError {
        CountriesError(reason: .invalidResponse, detail: String(describing: error))
    }
}
