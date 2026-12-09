import CountriesDomain

/// One page of the server's countries, as the repository works with it.
struct CountriesPage: Equatable, Sendable {
    let countries: [Country]
    /// How many records the server sent, those that could not be used
    /// included: the next page starts after them.
    let receivedCount: Int
    /// Whether the server has countries after this page.
    let hasMore: Bool
}
