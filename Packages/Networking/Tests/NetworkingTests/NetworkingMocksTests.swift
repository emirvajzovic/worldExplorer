import Foundation
import Networking
import NetworkingMocks
import Testing

@Suite("NetworkingMocks")
struct NetworkingMocksTests {
    @Test("NetworkProviderMock returns the stubbed decodable value and records the call")
    func providerMockReturnsStub() async throws {
        let mock = NetworkProviderMock()
        await mock.setRequestDecodableReturnValue(User(id: 1, name: "Ada"))

        let user: User = try await mock.request(SampleRequest(path: "users/1"))

        #expect(user == User(id: 1, name: "Ada"))
        #expect(await mock.requestDecodableCallsCount == 1)
        #expect(await mock.requestDecodableReceivedRequest?.path == "users/1")
    }

    @Test("NetworkProviderMock throws the stubbed error")
    func providerMockThrows() async {
        struct Boom: Error {}
        let mock = NetworkProviderMock()
        await mock.setRequestVoidError(Boom())

        await #expect(throws: Boom.self) {
            try await mock.request(SampleRequest(path: "x"))
        }
    }

    @Test("NetworkProviderMock.get returns stubbed data and records arguments")
    func providerMockGet() async throws {
        let mock = NetworkProviderMock()
        let payload = Data("hi".utf8)
        await mock.setGetReturnValue(payload)

        let data = try await mock.get(url: "u", headers: ["A": "B"], queryParameters: ["q": "1"])

        #expect(data == payload)
        #expect(await mock.getReceivedArguments?.url == "u")
        #expect(await mock.getReceivedArguments?.queryParameters?["q"] == "1")
    }

    @Test("NetworkInterceptorMock echoes the request by default and records adapt")
    func interceptorMockEchoes() async throws {
        let mock = NetworkInterceptorMock()
        let request = URLRequest(url: URL(string: "https://example.com")!)

        let adapted = try await mock.adapt(request)

        #expect(adapted == request)
        #expect(await mock.adaptCallsCount == 1)
    }

    @Test("NetworkInterceptorMock returns the stubbed retry request")
    func interceptorMockRetryStub() async throws {
        let mock = NetworkInterceptorMock()
        let replacement = URLRequest(url: URL(string: "https://example.com/retry")!)
        await mock.setRetryReturnValue(replacement)

        let response = HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: 401, httpVersion: nil, headerFields: nil)!
        let retried = try await mock.retry(URLRequest(url: URL(string: "https://example.com")!), dueTo: response, data: Data())

        #expect(retried == replacement)
        #expect(await mock.retryCallsCount == 1)
    }
}
