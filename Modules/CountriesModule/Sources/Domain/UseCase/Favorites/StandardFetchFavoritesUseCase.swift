import DI
import Logger

public final class StandardFetchFavoritesUseCase: FetchFavoritesUseCase, @unchecked Sendable {
    @Injected private var repository: any FavoritesRepository
    @Injected private var logger: any Logger

    public init() {}

    public func execute() async -> Set<String> {
        let codes = await repository.favoriteCodes()
        logger.log(.debug, "Fetched \(codes.count) favorites")
        return codes
    }
}
