import Foundation
import Networking

/// The requests the feature makes of the REST Countries API. Their paths are
/// resolved against the base URL of the app's network provider.
enum CountriesAPI: NetworkRequest, Equatable {
    /// The page of the whole list that starts after `offset` countries.
    case fetchCountries(offset: Int)
    /// The page, starting after `offset` countries, of the countries whose
    /// common name contains the text.
    case searchCountries(query: String, offset: Int)
    /// The country with the three-letter code. The answer is a page like the
    /// others, which holds no country when the server has none with the code.
    case countryDetails(code: String)

    /// The largest page the API gives.
    static let pageSize = 100

    /// The fields the app reads. Asking only for these keeps a page small.
    static let projection = [
        "names.common", "names.official", "codes.alpha_2", "codes.alpha_3", "flag.emoji", "region", "subregion",
        "population", "capitals", "currencies", "languages", "borders",
    ].joined(separator: ",")

    /// The versioned collection every request starts from.
    private static let collection = "countries/v5"

    var path: String {
        switch self {
        case .fetchCountries:
            Self.collection
        case .searchCountries:
            // The property a search reads: the common name alone. The `name`
            // aggregate also matches the alternate and native names, which
            // finds countries whose shown name does not hold the text.
            "\(Self.collection)/names.common"
        case let .countryDetails(code):
            "\(Self.collection)/codes.alpha_3/\(code)"
        }
    }

    var method: HTTPMethod {
        .get
    }

    var headers: [String: String] {
        [:]
    }

    var queryParameters: [String: String] {
        switch self {
        case let .fetchCountries(offset):
            Self.page(at: offset)
        case let .searchCountries(query, offset):
            Self.page(at: offset).merging(["q": query]) { current, _ in current }
        case .countryDetails:
            ["response_fields": Self.projection]
        }
    }

    var body: Data? {
        nil
    }

    /// The query of one page of a list: its size, where it starts, the fields.
    private static func page(at offset: Int) -> [String: String] {
        [
            "limit": String(pageSize),
            "offset": String(offset),
            "response_fields": projection,
        ]
    }
}
