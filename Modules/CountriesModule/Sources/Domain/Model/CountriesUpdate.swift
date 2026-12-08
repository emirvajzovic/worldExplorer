/// One step of fetching the countries.
public enum CountriesUpdate: Equatable, Sendable {
    /// The list the device holds. The network's answer follows, unless the
    /// list is still valid.
    case saved(CountrySnapshot)
    /// The list after one more page from the network, already saved. One
    /// follows for every page.
    case fresh(CountrySnapshot)
    /// The network could not be reached or did not answer properly; the list
    /// that was reported stays valid.
    case refreshFailed(CountriesError)
}
