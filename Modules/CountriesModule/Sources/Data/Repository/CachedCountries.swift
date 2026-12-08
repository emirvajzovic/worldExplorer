import CountriesDomain

/// What the cache holds: a list, and where it came from.
///
/// Only one list is cached: the network's when it could be reached, the
/// database's when the device was offline. The database's is there to be shown,
/// not to stand in for the network, so it never counts as valid.
struct CachedCountries: Equatable, Sendable {
    enum Source: Equatable, Sendable {
        case network
        case database
    }

    let snapshot: CountrySnapshot
    let source: Source
}
