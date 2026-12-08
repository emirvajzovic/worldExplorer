import Foundation
import Networking
import NetworkingMocks
import Testing

@Suite("StandardNetworkProvider")
struct StandardNetworkProviderTests {
    private func makeServer() -> StubServer { StubServer() }

    private func makeProvider(_ server: StubServer, interceptor: NetworkInterceptor? = nil) -> StandardNetworkProvider {
        StandardNetworkProvider(baseURL: server.baseURL, session: server.session, interceptor: interceptor)
    }

    // MARK: - Decoding

    @Test("Decodes a 2xx JSON body into the requested type")
    func decodesResponse() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200, data: userJSON(id: 7, name: "Grace")))
        let provider = makeProvider(server)

        let user: User = try await provider.request(SampleRequest(path: "users/7"))

        #expect(user == User(id: 7, name: "Grace"))
    }

    @Test("Resolves the request path against the base URL")
    func resolvesPath() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200, data: userJSON()))
        let provider = makeProvider(server)

        let _: User = try await provider.request(SampleRequest(path: "users/1"))

        let sent = server.recordedRequests().last
        #expect(sent?.url?.absoluteString == "https://\(server.host)/users/1")
    }

    @Test("Sends the request's method and headers")
    func sendsMethodAndHeaders() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200))
        let provider = makeProvider(server)

        try await provider.request(SampleRequest(
            path: "things",
            method: .post,
            headers: ["X-Custom": "yes"]
        ))

        let sent = server.recordedRequests().last
        #expect(sent?.httpMethod == "POST")
        #expect(sent?.value(forHTTPHeaderField: "X-Custom") == "yes")
    }

    @Test("Adds the request's query parameters after the path")
    func addsQueryParameters() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200, data: userJSON()))
        let provider = makeProvider(server)

        let _: User = try await provider.request(SampleRequest(
            path: "users",
            queryParameters: ["name": "Ada Lovelace", "limit": "1"]
        ))

        let sent = try #require(server.recordedRequests().last?.url)
        let components = try #require(URLComponents(url: sent, resolvingAgainstBaseURL: false))
        #expect(components.path == "/users")
        #expect(Set(components.queryItems ?? []) == [
            URLQueryItem(name: "name", value: "Ada Lovelace"),
            URLQueryItem(name: "limit", value: "1"),
        ])
    }

    @Test("A request without query parameters has no query")
    func noQueryWithoutParameters() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200, data: userJSON()))
        let provider = makeProvider(server)

        let _: User = try await provider.request(SampleRequest(path: "users/1"))

        #expect(server.recordedRequests().last?.url?.query == nil)
    }

    @Test("Malformed JSON surfaces as decodingError")
    func decodingError() async {
        let server = makeServer()
        server.enqueue(.init(statusCode: 200, data: Data("not json".utf8)))
        let provider = makeProvider(server)

        await #expect(throws: NetworkError.self) {
            let _: User = try await provider.request(SampleRequest(path: "users/1"))
        }
    }

    // MARK: - Status handling

    @Test("A non-2xx status throws serverError with the code")
    func serverError() async {
        let server = makeServer()
        server.enqueue(.init(statusCode: 500))
        let provider = makeProvider(server)

        do {
            let _: User = try await provider.request(SampleRequest(path: "boom"))
            Issue.record("Expected serverError to be thrown")
        } catch let NetworkError.serverError(statusCode) {
            #expect(statusCode == 500)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("A nil base URL throws invalidURL")
    func invalidBaseURL() async {
        let server = makeServer()
        let provider = StandardNetworkProvider(baseURL: nil, session: server.session)

        do {
            try await provider.request(SampleRequest(path: "x"))
            Issue.record("Expected invalidURL to be thrown")
        } catch NetworkError.invalidURL {
            // expected
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    // MARK: - Void request

    @Test("The discarding overload succeeds on 2xx without a body")
    func voidRequestSucceeds() async throws {
        let server = makeServer()
        server.enqueue(.init(statusCode: 204))
        let provider = makeProvider(server)

        try await provider.request(SampleRequest(path: "ping", method: .delete))

        #expect(server.recordedRequests().count == 1)
    }

    // MARK: - get(url:)

    @Test("get builds query parameters and forwards headers")
    func getBuildsQueryAndHeaders() async throws {
        let server = makeServer()
        let payload = Data("hello".utf8)
        server.enqueue(.init(statusCode: 200, data: payload))
        let provider = makeProvider(server)

        let data = try await provider.get(
            url: server.url(path: "search"),
            headers: ["Accept": "text/plain"],
            queryParameters: ["q": "swift"]
        )

        #expect(data == payload)
        let sent = server.recordedRequests().last
        #expect(sent?.url?.query?.contains("q=swift") == true)
        #expect(sent?.value(forHTTPHeaderField: "Accept") == "text/plain")
    }

    // MARK: - Interceptor: adapt

    @Test("The interceptor adapts every outgoing request")
    func interceptorAdapts() async throws {
        let server = makeServer()
        let interceptor = NetworkInterceptorMock()
        server.enqueue(.init(statusCode: 200, data: userJSON()))
        let provider = makeProvider(server, interceptor: interceptor)

        let _: User = try await provider.request(SampleRequest(path: "users/1"))

        #expect(await interceptor.adaptCallsCount == 1)
    }

    @Test("TokenAuthInterceptor stamps a bearer token")
    func tokenInterceptorStampsBearer() async throws {
        let server = makeServer()
        let interceptor = TokenAuthInterceptor(accessToken: "abc123") { "unused" }
        server.enqueue(.init(statusCode: 200, data: userJSON()))
        let provider = makeProvider(server, interceptor: interceptor)

        let _: User = try await provider.request(SampleRequest(path: "users/1"))

        let sent = server.recordedRequests().last
        #expect(sent?.value(forHTTPHeaderField: "Authorization") == "Bearer abc123")
    }

    // MARK: - Interceptor: 401 retry

    @Test("A 401 triggers a token refresh and a successful replay")
    func retriesOn401() async throws {
        let server = makeServer()
        let interceptor = TokenAuthInterceptor(accessToken: "stale") { "fresh" }
        // First attempt is rejected, the replay succeeds.
        server.enqueue(.init(statusCode: 401))
        server.enqueue(.init(statusCode: 200, data: userJSON(id: 9, name: "Linus")))
        let provider = makeProvider(server, interceptor: interceptor)

        let user: User = try await provider.request(SampleRequest(path: "users/9"))

        #expect(user == User(id: 9, name: "Linus"))
        let requests = server.recordedRequests()
        #expect(requests.count == 2)
        #expect(requests.first?.value(forHTTPHeaderField: "Authorization") == "Bearer stale")
        #expect(requests.last?.value(forHTTPHeaderField: "Authorization") == "Bearer fresh")
    }

    @Test("A 401 the interceptor declines to retry surfaces as serverError")
    func unrecovered401Throws() async {
        let server = makeServer()
        let interceptor = NetworkInterceptorMock() // retry returns nil by default
        server.enqueue(.init(statusCode: 401))
        let provider = makeProvider(server, interceptor: interceptor)

        do {
            let _: User = try await provider.request(SampleRequest(path: "users/1"))
            Issue.record("Expected serverError to be thrown")
        } catch let NetworkError.serverError(statusCode) {
            #expect(statusCode == 401)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
        #expect(await interceptor.retryCallsCount == 1)
    }
}
