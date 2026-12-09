import Foundation

/// A description of a single HTTP call, resolved against the provider's base URL.
///
/// Conform your endpoint types to this protocol — usually an `enum` of routes —
/// and hand them to a ``NetworkProvider``. The protocol refines `Sendable`, so a
/// request value can be created on one actor and executed on another without a
/// data race.
public protocol NetworkRequest: Sendable {
    /// Path appended to the provider's base URL (e.g. `"users/42"`).
    var path: String { get }
    /// HTTP verb for the call.
    var method: HTTPMethod { get }
    /// Header fields sent with the request.
    var headers: [String: String] { get }
    /// Query items added to the URL after the path. None unless the request
    /// provides them.
    var queryParameters: [String: String] { get }
    /// Raw request body, or `nil` for methods without one.
    var body: Data? { get }
}

public extension NetworkRequest {
    var queryParameters: [String: String] { [:] }
}
