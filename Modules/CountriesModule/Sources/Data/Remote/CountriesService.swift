import CountriesDomain

/// One page of the server's list of countries.
public struct CountriesPage: Equatable, Sendable {
    public let countries: [Country]
    /// Whether the server has countries after this page.
    public let hasMore: Bool

    public init(countries: [Country], hasMore: Bool) {
        self.countries = countries
        self.hasMore = hasMore
    }
}

/// The remote source of countries.
public protocol CountriesService: Sendable {
    /// The page of the server's list that starts after `offset` countries.
    ///
    /// - Throws: ``CountriesError``, or `CancellationError` when the task was cancelled.
    func fetchCountriesPage(offset: Int) async throws -> CountriesPage

    /// Every country whose common name contains the text. Nothing else the
    /// server knows of a country is searched.
    ///
    /// - Throws: ``CountriesError``, or `CancellationError` when the task was cancelled.
    func searchCountries(named query: String) async throws -> [Country]
}
