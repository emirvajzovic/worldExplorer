import CountriesDomain
import CountriesTestSupport
import Foundation
import Networking
@testable import CountriesData

/// A network that answers the feature's requests from a script, one answer per
/// request, and keeps what it was asked. A request after the script's end fails.
actor ScriptedNetworkProvider: NetworkProvider {
    /// What the network does with one request.
    enum Answer: Sendable {
        case body(Data)
        case failure(any Error)

        /// A page of countries, as the server sends it.
        static func page(_ countries: [Country], more: Bool = false) -> Answer {
            .body(CountriesJSON.page(countries, more: more))
        }

        /// A body written out by hand.
        static func json(_ text: String) -> Answer {
            .body(Data(text.utf8))
        }

        /// The device does not reach the server.
        static var offline: Answer {
            .failure(URLError(.notConnectedToInternet))
        }

        /// The server answers with a status that is not a success.
        static func status(_ code: Int) -> Answer {
            .failure(NetworkError.serverError(statusCode: code))
        }
    }

    private var answers: [Answer]
    private var gates: [Int: Gate] = [:]
    /// Every request, in the order they were made.
    private(set) var requests: [CountriesAPI] = []

    init(_ answers: Answer...) {
        self.answers = answers
    }

    /// Makes the request at the index, counted from zero, wait for the gate
    /// before it is answered.
    func holdRequest(at index: Int, with gate: Gate) {
        gates[index] = gate
    }

    func request<T: Decodable & Sendable>(_ request: any NetworkRequest) async throws -> T {
        guard let request = request as? CountriesAPI else { throw URLError(.unsupportedURL) }

        let index = requests.count
        requests.append(request)
        let answer = answers.isEmpty ? nil : answers.removeFirst()
        if let gate = gates[index] {
            await gate.wait()
        }

        switch answer {
        case let .body(data):
            // As the real provider does: a body of another shape is its decoding error.
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw NetworkError.decodingError(error)
            }
        case let .failure(error):
            throw error
        case nil:
            throw URLError(.badServerResponse)
        }
    }

    func request(_: any NetworkRequest) async throws {
        throw URLError(.unsupportedURL)
    }

    func get(url _: String, headers _: [String: String]?, queryParameters _: [String: String]?) async throws -> Data {
        throw URLError(.unsupportedURL)
    }
}

/// Countries written the way the server sends them, so a test can say what
/// the network answers in the app's own terms.
enum CountriesJSON {
    static func page(_ countries: [Country], more: Bool = false) -> Data {
        let body: [String: Any] = [
            "data": [
                "objects": countries.map(object(for:)),
                "meta": ["more": more],
            ],
        ]
        return (try? JSONSerialization.data(withJSONObject: body)) ?? Data()
    }

    private static func object(for country: Country) -> [String: Any] {
        var object: [String: Any] = [
            "names": ["common": country.commonName, "official": country.officialName],
            "codes": ["alpha_2": country.alpha2Code, "alpha_3": country.code],
            "flag": ["emoji": country.flagEmoji],
            "region": country.region,
            "population": country.population,
            "capitals": country.capitals.map { ["name": $0] },
            "currencies": country.currencies.map(object(for:)),
            "languages": country.languages.map { ["name": $0] },
            "borders": country.borderCodes,
        ]
        if let subregion = country.subregion {
            object["subregion"] = subregion
        }
        return object
    }

    private static func object(for currency: Currency) -> [String: Any] {
        var object = ["code": currency.code, "name": currency.name]
        if let symbol = currency.symbol {
            object["symbol"] = symbol
        }
        return object
    }
}
