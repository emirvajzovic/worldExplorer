import Foundation

/// Performs HTTP requests and decodes their responses.
///
/// The protocol refines `Sendable`, so a provider can be stored in a dependency
/// container and shared freely across actors and tasks. Decoded models are
/// constrained to `Sendable` so a value returned from `request(_:)` can safely
/// cross back to whichever actor awaited it.
///
/// The default implementation is ``StandardNetworkProvider``; ``NetworkProviderMock``
/// (in `NetworkingMocks`) is a spy for tests.
public protocol NetworkProvider: Sendable {
    /// Performs `request` and decodes the response body into `T`.
    func request<T: Decodable & Sendable>(_ request: NetworkRequest) async throws -> T
    /// Performs `request`, discarding the response body.
    func request(_ request: NetworkRequest) async throws

    /// Performs a GET against an absolute `url`, returning the raw body.
    func get(url: String,
             headers: [String: String]?,
             queryParameters: [String: String]?) async throws -> Data
}
