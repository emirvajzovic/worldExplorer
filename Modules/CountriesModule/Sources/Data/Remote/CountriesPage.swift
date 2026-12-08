import CountriesDomain

/// One page of the server's countries, as the repository works with it.
struct CountriesPage: Equatable, Sendable {
    let countries: [Country]
    /// Whether the server has countries after this page.
    let hasMore: Bool
}
