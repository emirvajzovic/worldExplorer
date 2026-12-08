import Cache
import CountriesDomain
import DI
import Foundation
import Logger

/// The favorite countries, kept as a JSON list of codes under one key of the
/// store registered as ``CountriesCacheName/favorites``.
public actor StandardFavoritesRepository: FavoritesRepository {
    static let cacheKey = "codes"

    @Injected(name: CountriesCacheName.favorites) private var cache: any Cache
    @Injected private var logger: any Logger

    public init() {}

    public func favoriteCodes() async -> Set<String> {
        guard let data: Data = await cache.value(forKey: Self.cacheKey),
              let codes = try? JSONDecoder().decode([String].self, from: data)
        else {
            logger.log(.debug, "No favorites are saved")
            return []
        }
        logger.log(.debug, "Read \(codes.count) favorites")
        return Set(codes)
    }
}
