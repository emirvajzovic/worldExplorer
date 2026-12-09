import Foundation

/// The default ``NetworkProvider``, built on `URLSession`.
///
/// It resolves each ``NetworkRequest`` against `baseURL`, adds the request's
/// query parameters, runs it through the optional ``NetworkInterceptor``,
/// validates the status code, and (for the decoding overload) decodes the body
/// with a fresh `JSONDecoder`.
///
/// The type is `Sendable`: all of its stored state is immutable and each stored
/// value is itself `Sendable`, so one provider can back an entire app and be
/// shared across actors.
public final class StandardNetworkProvider: NetworkProvider {
    private let baseURL: URL?
    private let session: URLSession
    private let interceptor: NetworkInterceptor?

    /// - Parameters:
    ///   - baseURL: Base URL that request paths are appended to.
    ///   - session: `URLSession` used for transport; defaults to `.shared`.
    ///   - interceptor: Optional hook to adapt/retry requests.
    public init(baseURL: URL?, session: URLSession = .shared, interceptor: NetworkInterceptor? = nil) {
        self.baseURL = baseURL
        self.session = session
        self.interceptor = interceptor
    }

    public func request<T: Decodable & Sendable>(_ request: NetworkRequest) async throws -> T {
        let data = try await makeRequest(request)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }

    public func request(_ request: NetworkRequest) async throws {
        _ = try await makeRequest(request)
    }

    public func get(url: String,
                    headers: [String: String]? = nil,
                    queryParameters: [String: String]? = nil) async throws -> Data
    {
        guard var urlComponents = URLComponents(string: url) else {
            throw NetworkError.invalidURL
        }

        if let queryParameters = queryParameters {
            urlComponents.queryItems = queryParameters.map { URLQueryItem(name: $0.key, value: $0.value) }
        }

        guard let finalURL = urlComponents.url else {
            throw NetworkError.invalidURL
        }

        var urlRequest = URLRequest(url: finalURL)
        urlRequest.httpMethod = HTTPMethod.get.rawValue
        urlRequest.allHTTPHeaderFields = headers

        return try await makeRequest(urlRequest)
    }

    private func makeRequest(_ request: NetworkRequest) async throws -> Data {
        guard let baseURL = baseURL else {
            throw NetworkError.invalidURL
        }

        var url = baseURL.appendingPathComponent(request.path)
        if !request.queryParameters.isEmpty {
            guard var urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
                throw NetworkError.invalidURL
            }
            urlComponents.queryItems = request.queryParameters.map { URLQueryItem(name: $0.key, value: $0.value) }
            guard let urlWithQuery = urlComponents.url else {
                throw NetworkError.invalidURL
            }
            url = urlWithQuery
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.allHTTPHeaderFields = request.headers
        urlRequest.httpBody = request.body

        return try await makeRequest(urlRequest)
    }

    private func makeRequest(_ urlRequest: URLRequest) async throws -> Data {
        // Let the interceptor stamp/sign the outgoing request.
        let adaptedRequest = try await interceptor?.adapt(urlRequest) ?? urlRequest

        // Perform the request. Status validation is deferred until *after* the
        // 401-retry opportunity, so an interceptor can refresh credentials and
        // replay before the caller sees a `serverError`.
        let (data, httpResponse) = try await performRequest(adaptedRequest)

        // On 401, give the interceptor a chance to recover (e.g. refresh a
        // token) and replay the request once.
        if httpResponse.statusCode == 401, let interceptor {
            if let retryRequest = try await interceptor.retry(adaptedRequest, dueTo: httpResponse, data: data) {
                let finalRequest = try await interceptor.adapt(retryRequest)
                let (retryData, retryResponse) = try await performRequest(finalRequest)
                try validate(retryResponse)
                return retryData
            }
        }

        try validate(httpResponse)
        return data
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (data, httpResponse)
    }

    private func validate(_ httpResponse: HTTPURLResponse) throws {
        guard 200 ..< 300 ~= httpResponse.statusCode else {
            throw NetworkError.serverError(statusCode: httpResponse.statusCode)
        }
    }
}
