import Foundation
import Networking
import Testing

/// Exercises the Swift 6 concurrency contract: the provider is `Sendable` and can
/// be shared by many tasks at once, and the token interceptor serializes the
/// concurrent refreshes those requests trigger without a data race.
@Suite("Networking concurrency")
struct ConcurrencyTests {
    @Test("A shared provider serves many concurrent requests safely")
    func sharedProviderIsConcurrencySafe() async throws {
        let server = StubServer()
        for i in 0 ..< 200 {
            server.enqueue(.init(statusCode: 200, data: userJSON(id: i, name: "n\(i)")))
        }
        let provider = StandardNetworkProvider(baseURL: server.baseURL, session: server.session)

        let total = await withTaskGroup(of: Bool.self) { group in
            for _ in 0 ..< 200 {
                // The same `provider` value is captured by every child task —
                // this only compiles because `NetworkProvider` is `Sendable`.
                group.addTask {
                    let user: User? = try? await provider.request(SampleRequest(path: "users"))
                    return user != nil
                }
            }
            return await group.reduce(0) { $0 + ($1 ? 1 : 0) }
        }

        #expect(total == 200)
    }

    @Test("Concurrent 401s share one actor-isolated interceptor without racing")
    func concurrentRefreshesAreSerialized() async throws {
        let server = StubServer()
        // Reject anything not carrying the refreshed token; accept once refreshed.
        // Content-based (not FIFO) so the result is deterministic under load.
        server.respond { request in
            if request.value(forHTTPHeaderField: "Authorization") == "Bearer refreshed" {
                return .init(statusCode: 200, data: userJSON())
            }
            return .init(statusCode: 401)
        }
        let interceptor = TokenAuthInterceptor(accessToken: "start") { "refreshed" }
        let provider = StandardNetworkProvider(
            baseURL: server.baseURL,
            session: server.session,
            interceptor: interceptor
        )

        let successes = await withTaskGroup(of: Bool.self) { group in
            for _ in 0 ..< 100 {
                group.addTask {
                    let user: User? = try? await provider.request(SampleRequest(path: "users"))
                    return user != nil
                }
            }
            return await group.reduce(0) { $0 + ($1 ? 1 : 0) }
        }

        // Every request recovers via the shared actor-isolated interceptor.
        #expect(successes == 100)
    }
}
