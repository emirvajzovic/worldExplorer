import Cache
import CountriesDomain
import DI
import Foundation
import Logger

/// The favorite countries, kept as a JSON list of codes under one key of the
/// store registered as ``CountriesCacheName/favorites``.
///
/// The codes are read from the store once, and then kept: every change is
/// made to them first and the whole set is written back after, so two changes
/// in quick succession are both kept.
public actor StandardFavoritesRepository: FavoritesRepository {
    static let cacheKey = "codes"

    @Injected(name: CountriesCacheName.favorites) private var cache: any Cache
    @Injected private var logger: any Logger

    /// The favorites as they were read, with every change made since; nil
    /// until they are read.
    private var codes: Set<String>?

    public init() {}

    public func favoriteCodes() async -> Set<String> {
        await loadedCodes()
    }

    public func addFavorite(code: String) async {
        var codes = await loadedCodes()
        guard codes.insert(code).inserted else { return }

        await save(codes)
    }

    public func removeFavorite(code: String) async {
        var codes = await loadedCodes()
        guard codes.remove(code) != nil else { return }

        await save(codes)
    }

    /// The favorites, read from the store the first time.
    private func loadedCodes() async -> Set<String> {
        if let codes { return codes }

        let read = await readCodes()
        // Another call may have read them, or changed them, while this one
        // was reading.
        if let codes { return codes }
        codes = read
        return read
    }

    /// Keeps the codes and writes them to the store.
    private func save(_ codes: Set<String>) async {
        self.codes = codes
        guard let data = try? JSONEncoder().encode(codes.sorted()) else { return }

        await cache.insert(data, forKey: Self.cacheKey)
        logger.log(.debug, "Saved \(codes.count) favorites")
    }

    /// The codes in the store; none when nothing was saved or what was saved
    /// cannot be read.
    private func readCodes() async -> Set<String> {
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
