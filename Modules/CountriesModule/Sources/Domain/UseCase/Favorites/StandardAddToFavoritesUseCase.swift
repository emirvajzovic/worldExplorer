import DI
import Logger

public final class StandardAddToFavoritesUseCase: AddToFavoritesUseCase, @unchecked Sendable {
    @Injected private var repository: any FavoritesRepository
    @Injected private var logger: any Logger

    public init() {}

    public func execute(code: String) async {
        logger.log(.debug, "Adding a favorite")
        await repository.addFavorite(code: code)
    }
}
