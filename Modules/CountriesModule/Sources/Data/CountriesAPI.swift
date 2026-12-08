import Foundation

enum CountriesAPI {
    static let baseURL = URL(string: "https://api.restcountries.com/countries/v5")!

    /// The largest page the API gives.
    static let pageSize = 100
}
