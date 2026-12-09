import Foundation

/// A ``NetworkInterceptor`` that attaches a bearer token and refreshes it on 401.
///
/// It stamps `Authorization: Bearer <token>` onto every outgoing request. When
/// the server answers `401 Unauthorized`, it calls `refreshTokenProvider` to
/// obtain a fresh token, stores it, and replays the request with the new value.
///
/// The stored token is mutable, so the type is an `actor`: refreshes triggered
/// by concurrent requests are serialized, and the token is never read and
/// written from two tasks at once.
public actor TokenAuthInterceptor: NetworkInterceptor {
    private var accessToken: String
    private let refreshTokenProvider: @Sendable () async throws -> String

    /// - Parameters:
    ///   - accessToken: The initial bearer token.
    ///   - refreshTokenProvider: Async source of a replacement token, invoked on 401.
    public init(
        accessToken: String,
        refreshTokenProvider: @escaping @Sendable () async throws -> String
    ) {
        self.accessToken = accessToken
        self.refreshTokenProvider = refreshTokenProvider
    }

    public func adapt(_ request: URLRequest) async throws -> URLRequest {
        var modifiedRequest = request
        modifiedRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        return modifiedRequest
    }

    public func retry(_ request: URLRequest, dueTo response: HTTPURLResponse, data _: Data) async throws -> URLRequest? {
        guard response.statusCode == 401 else {
            return nil
        }

        let newToken = try await refreshTokenProvider()
        accessToken = newToken

        var newRequest = request
        newRequest.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
        return newRequest
    }
}
