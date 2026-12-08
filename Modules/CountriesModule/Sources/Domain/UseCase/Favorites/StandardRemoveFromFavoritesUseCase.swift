import DI
import Logger

public final class StandardRemoveFromFavoritesUseCase: RemoveFromFavoritesUseCase, @unchecked Sendable {
    @Injected private var repository: any FavoritesRepository
    @Injected private var logger: any Logger

    public init() {}

    public func execute(code: String) async {
        logger.log(.debug, "Removing a favorite")
        await repository.removeFavorite(code: code)
    }
}
