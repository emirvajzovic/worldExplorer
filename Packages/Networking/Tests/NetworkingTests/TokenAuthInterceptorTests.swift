import Foundation
import Networking
import Testing

@Suite("TokenAuthInterceptor")
struct TokenAuthInterceptorTests {
    private let url = URL(string: "https://example.com/resource")!

    private func response(_ code: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
    }

    @Test("adapt attaches the current bearer token")
    func adaptAttachesToken() async throws {
        let interceptor = TokenAuthInterceptor(accessToken: "token-1") { "unused" }

        let adapted = try await interceptor.adapt(URLRequest(url: url))

        #expect(adapted.value(forHTTPHeaderField: "Authorization") == "Bearer token-1")
    }

    @Test("retry refreshes the token and re-stamps the request on 401")
    func retryRefreshesOn401() async throws {
        let interceptor = TokenAuthInterceptor(accessToken: "old") { "new" }

        let retried = try await interceptor.retry(URLRequest(url: url), dueTo: response(401), data: Data())

        #expect(retried?.value(forHTTPHeaderField: "Authorization") == "Bearer new")
    }

    @Test("After a refresh, subsequent adapts use the new token")
    func adaptUsesRefreshedToken() async throws {
        let interceptor = TokenAuthInterceptor(accessToken: "old") { "new" }

        _ = try await interceptor.retry(URLRequest(url: url), dueTo: response(401), data: Data())
        let adapted = try await interceptor.adapt(URLRequest(url: url))

        #expect(adapted.value(forHTTPHeaderField: "Authorization") == "Bearer new")
    }

    @Test("retry gives up (returns nil) for non-401 responses")
    func retryIgnoresNon401() async throws {
        let interceptor = TokenAuthInterceptor(accessToken: "old") { "new" }

        let retried = try await interceptor.retry(URLRequest(url: url), dueTo: response(500), data: Data())

        #expect(retried == nil)
    }

    @Test("A throwing refresh provider propagates its error")
    func refreshErrorPropagates() async {
        struct RefreshFailed: Error {}
        let interceptor = TokenAuthInterceptor(accessToken: "old") { throw RefreshFailed() }

        await #expect(throws: RefreshFailed.self) {
            _ = try await interceptor.retry(URLRequest(url: self.url), dueTo: self.response(401), data: Data())
        }
    }
}
