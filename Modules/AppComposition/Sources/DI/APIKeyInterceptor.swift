import Foundation
import Networking

/// Puts the API key on every request, the way the REST Countries API reads it:
/// `Authorization: Bearer <key>`.
struct APIKeyInterceptor: NetworkInterceptor {
    let apiKey: String

    func adapt(_ request: URLRequest) async throws -> URLRequest {
        var request = request
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        return request
    }

    /// A key that was rejected stays rejected: there is nothing to retry with.
    func retry(_: URLRequest, dueTo _: HTTPURLResponse, data _: Data) async throws -> URLRequest? {
        nil
    }
}
