import Foundation

/// A minimal lock-protected box, so shared test state is `Sendable` without
/// `@unchecked` leaking into the tests themselves.
final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) { self.value = value }

    func withLock<R>(_ body: (inout Value) -> R) -> R {
        lock.lock()
        defer { lock.unlock() }
        return body(&value)
    }
}

/// A `URLProtocol` that answers requests from an in-memory queue of stubbed
/// responses and records every request it loads.
///
/// State is keyed by the request's **host**, and each ``StubServer`` owns a
/// unique host, so tests are fully isolated and can run in parallel — no global
/// queue to drain out from under a sibling suite. The `URLProtocol` machinery
/// runs on arbitrary threads, so the registry lives behind a `Locked`.
final class StubURLProtocol: URLProtocol {
    struct Stub: Sendable {
        var statusCode: Int
        var data: Data
        var headerFields: [String: String]

        init(statusCode: Int, data: Data = Data(), headerFields: [String: String] = [:]) {
            self.statusCode = statusCode
            self.data = data
            self.headerFields = headerFields
        }
    }

    private struct HostState {
        var stubs: [Stub] = []
        var requests: [URLRequest] = []
        var handler: (@Sendable (URLRequest) -> Stub)?
    }

    private static let registry = Locked([String: HostState]())

    static func register(host: String) {
        registry.withLock { $0[host] = HostState() }
    }

    static func enqueue(_ stub: Stub, host: String) {
        registry.withLock { $0[host, default: HostState()].stubs.append(stub) }
    }

    /// Installs a content-based responder. When set, it answers every request
    /// (ignoring the queue), so concurrent tests don't depend on FIFO ordering.
    static func setHandler(_ handler: @escaping @Sendable (URLRequest) -> Stub, host: String) {
        registry.withLock { $0[host, default: HostState()].handler = handler }
    }

    static func recordedRequests(host: String) -> [URLRequest] {
        registry.withLock { $0[host]?.requests ?? [] }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let host = request.url?.host ?? ""
        let stub: Stub? = Self.registry.withLock { registry in
            registry[host]?.requests.append(request)
            if let handler = registry[host]?.handler {
                return handler(request)
            }
            guard registry[host]?.stubs.isEmpty == false else { return nil }
            return registry[host]?.stubs.removeFirst()
        }

        guard let stub, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        let response = HTTPURLResponse(
            url: url,
            statusCode: stub.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: stub.headerFields
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: stub.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

/// A self-contained stub HTTP server for one test: a unique host, a `URLSession`
/// wired to ``StubURLProtocol``, and helpers to queue responses and inspect the
/// requests that arrived.
struct StubServer {
    let host: String
    let session: URLSession

    /// Base URL a ``StandardNetworkProvider`` should be built against.
    var baseURL: URL { URL(string: "https://\(host)")! }

    init() {
        // A unique, DNS-valid host per server keeps concurrent tests isolated.
        host = "stub-\(UUID().uuidString.lowercased()).example.test"
        StubURLProtocol.register(host: host)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        session = URLSession(configuration: configuration)
    }

    /// An absolute URL on this server, for the `get(url:)` overload.
    func url(path: String) -> String { "https://\(host)/\(path)" }

    func enqueue(_ stub: StubURLProtocol.Stub) { StubURLProtocol.enqueue(stub, host: host) }

    /// Answers every request from `handler` instead of the queue.
    func respond(_ handler: @escaping @Sendable (URLRequest) -> StubURLProtocol.Stub) {
        StubURLProtocol.setHandler(handler, host: host)
    }

    func recordedRequests() -> [URLRequest] { StubURLProtocol.recordedRequests(host: host) }
}
