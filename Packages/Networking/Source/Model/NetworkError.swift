import Foundation

/// Errors surfaced by a ``NetworkProvider``.
///
/// The `decodingError`, `encodingError`, and `unknownError` cases carry the
/// underlying `Error` so callers can inspect the root cause. Errors are only
/// ever thrown (never shared across tasks), so this type intentionally does not
/// refine `Sendable`.
public enum NetworkError: Error {
    /// The request URL could not be formed.
    case invalidURL
    /// The response contained no body when one was expected.
    case noData
    /// The response body could not be decoded into the requested type.
    case decodingError(Error)
    /// The request body could not be encoded.
    case encodingError(Error)
    /// The server returned a non-2xx status code.
    case serverError(statusCode: Int)
    /// An error that does not fit the cases above.
    case unknownError(Error)
}
