import Foundation

/// A hook that can mutate outgoing requests and retry failed ones.
///
/// An interceptor is invoked by ``StandardNetworkProvider`` around every call:
/// ``adapt(_:)`` runs before the request is sent (to attach headers, sign it,
/// …) and ``retry(_:dueTo:data:)`` runs after an authorization failure to
/// recover and try again.
///
/// The protocol refines `Sendable`, so an interceptor can be shared by a
/// provider that itself crosses actors. Interceptors that hold mutable state
/// (a rotating token, say) should be implemented as an `actor` — see
/// ``TokenAuthInterceptor``.
public protocol NetworkInterceptor: Sendable {
    /// Returns a possibly-modified copy of `request` to send in its place.
    func adapt(_ request: URLRequest) async throws -> URLRequest
    /// Returns a request to retry after a failure, or `nil` to give up.
    func retry(_ request: URLRequest, dueTo response: HTTPURLResponse, data: Data) async throws -> URLRequest?
}
