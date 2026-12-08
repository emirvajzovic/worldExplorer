/// The names under which the feature's two caches are registered in the
/// dependency container.
public enum CountriesCacheName {
    /// The list of countries in use, kept in memory until it expires.
    public static let snapshot = "countries.snapshot"
    /// The codes of the favorite countries.
    public static let favorites = "countries.favorites"
}
