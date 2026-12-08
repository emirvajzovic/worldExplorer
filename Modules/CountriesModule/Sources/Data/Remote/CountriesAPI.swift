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
        }
    }

    var method: HTTPMethod {
        .get
    }

    var headers: [String: String] {
        [:]
    }

    var queryParameters: [String: String] {
        var parameters = [
            "limit": String(Self.pageSize),
            "offset": String(offset),
            "response_fields": Self.projection,
        ]
        if case let .searchCountries(query, _) = self {
            parameters["q"] = query
        }
        return parameters
    }

    var body: Data? {
        nil
    }

    private var offset: Int {
        switch self {
        case let .fetchCountries(offset), let .searchCountries(_, offset):
            offset
        }
    }
}
