/// A country, and the countries on its borders that the list the device holds
/// knows.
public struct CountryDetails: Equatable, Sendable {
    public let country: Country
    /// The countries whose codes are in ``Country/borderCodes``, in the order
    /// of the codes. A code the list does not hold has no country here.
    public let neighbors: [Country]

    public init(country: Country, neighbors: [Country]) {
        self.country = country
        self.neighbors = neighbors
    }
}
