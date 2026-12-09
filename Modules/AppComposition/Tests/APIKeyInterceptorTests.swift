import Foundation
import Testing
@testable import AppComposition

struct APIKeyInterceptorTests {
    static let url = URL(string: "https://example.com/countries")!

    @Test func putsTheKeyOnTheRequest() async throws {
        let sut = APIKeyInterceptor(apiKey: "rc_live_abc")

        let adapted = try await sut.adapt(URLRequest(url: Self.url))

        #expect(adapted.value(forHTTPHeaderField: "Authorization") == "Bearer rc_live_abc")
    }

    @Test func leavesTheRestOfTheRequestAsItWas() async throws {
        let sut = APIKeyInterceptor(apiKey: "rc_live_abc")
        var request = URLRequest(url: Self.url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let adapted = try await sut.adapt(request)

        #expect(adapted.url == Self.url)
        #expect(adapted.value(forHTTPHeaderField: "Accept") == "application/json")
    }

    @Test func doesNotRetryARejectedRequest() async throws {
        let sut = APIKeyInterceptor(apiKey: "rc_live_abc")
        let response = try #require(HTTPURLResponse(url: Self.url, statusCode: 401, httpVersion: nil, headerFields: nil))

        let retry = try await sut.retry(URLRequest(url: Self.url), dueTo: response, data: Data())

        #expect(retry == nil)
    }
}
