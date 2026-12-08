/// The codes of the countries the user marked as favorites.
public protocol FetchFavoritesUseCase: Sendable {
    func execute() async -> Set<String>
}
