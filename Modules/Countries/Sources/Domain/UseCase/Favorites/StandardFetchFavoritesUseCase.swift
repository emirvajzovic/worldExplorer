import DI

public final class StandardFetchFavoritesUseCase: FetchFavoritesUseCase, @unchecked Sendable {
    @Injected private var repository: any FavoritesRepository

    public init() {}

    public func execute() async -> Set<String> {
        await repository.favoriteCodes()
    }
}
