import CountriesDomain

public extension CountriesConfiguration {
    /// The configuration most tests want: a real key, and no pause before a search.
    static let testing = CountriesConfiguration(isDemoMode: false, searchDebounce: .zero)
}
