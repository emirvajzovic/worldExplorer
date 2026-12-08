public protocol FavoritesRepository: Sendable {
    /// The codes of the countries the user marked as favorites.
    func favoriteCodes() async -> Set<String>
}
