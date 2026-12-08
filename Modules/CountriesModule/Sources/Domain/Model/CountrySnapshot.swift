import Foundation

/// The list of countries as one fetch returned it, and when.
public struct CountrySnapshot: Codable, Equatable, Sendable {
    public let fetchedAt: Date
    public let countries: [Country]

    public init(fetchedAt: Date, countries: [Country]) {
        self.fetchedAt = fetchedAt
        self.countries = countries
    }
}
