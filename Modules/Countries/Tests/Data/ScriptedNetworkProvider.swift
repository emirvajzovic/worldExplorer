import Foundation
import Networking

/// A network that answers `get` from a script, one answer per call, and keeps
/// what it was asked.
actor ScriptedNetworkProvider: NetworkProvider {
    struct Call: Equatable, Sendable {
        let url: String
        let headers: [String: String]?
        let queryParameters: [String: String]?
    }

    private var answers: [Result<Data, any Error>]
    private(set) var calls: [Call] = []

    init(_ answers: [Result<Data, any Error>]) {
        self.answers = answers
    }

    init(pages: [String]) {
        answers = pages.map { .success(Data($0.utf8)) }
    }

    func get(url: String, headers: [String: String]?, queryParameters: [String: String]?) async throws -> Data {
        calls.append(Call(url: url, headers: headers, queryParameters: queryParameters))
        guard !answers.isEmpty else { throw URLError(.badServerResponse) }
        return try answers.removeFirst().get()
    }

    func request<T: Decodable & Sendable>(_: any NetworkRequest) async throws -> T {
        throw URLError(.unsupportedURL)
    }

    func request(_: any NetworkRequest) async throws {
        throw URLError(.unsupportedURL)
    }
}
