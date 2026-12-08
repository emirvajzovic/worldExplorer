import Foundation
import Networking

/// A concrete ``NetworkRequest`` for tests.
struct SampleRequest: NetworkRequest {
    var path: String
    var method: HTTPMethod = .get
    var headers: [String: String] = [:]
    var queryParameters: [String: String] = [:]
    var body: Data?
}

/// A `Decodable & Sendable` response model for tests.
struct User: Codable, Equatable, Sendable {
    let id: Int
    let name: String
}

let sampleBaseURL = URL(string: "https://example.com")!

func userJSON(id: Int = 1, name: String = "Ada") -> Data {
    Data(#"{"id":\#(id),"name":"\#(name)"}"#.utf8)
}
