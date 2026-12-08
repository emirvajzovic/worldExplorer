public protocol FavoritesRepository: Sendable {
    /// The codes of the countries the user marked as favorites.
    func favoriteCodes() async -> Set<String>
    /// Marks the country as a favorite and saves the favorites. A country
    /// that is one already stays one.
    func addFavorite(code: String) async
    /// Takes the country out of the favorites and saves them. A country that
    /// is not one changes nothing.
    func removeFavorite(code: String) async
}
