import Foundation

/// The list of countries as one fetch returned it, and when.
public struct CountrySnapshot: Codable, Equatable, Sendable {
    public let fetchedAt: Date
    public let countries: [Country]
    /// `false` while the list holds only the pages of a fetch that has not
    /// reached the server's last page yet, or never did: countries are
    /// missing from it.
    public let isComplete: Bool

    public init(fetchedAt: Date, countries: [Country], isComplete: Bool = true) {
        self.fetchedAt = fetchedAt
        self.countries = countries
        self.isComplete = isComplete
    }
}
