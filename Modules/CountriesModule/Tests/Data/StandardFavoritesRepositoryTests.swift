import Cache
import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesData

@Suite(.freshContainer)
struct StandardFavoritesRepositoryTests {
    @Test func nothingIsAFavoriteAtFirst() async {
        let sut = makeSUT(cache: Self.temporaryCache())
        #expect(await sut.favoriteCodes().isEmpty)
    }

    @Test func readsTheSavedCodes() async throws {
        let cache = Self.temporaryCache()
        try await cache.insert(JSONEncoder().encode(["DEU", "FRA"]), forKey: StandardFavoritesRepository.cacheKey)
        let sut = makeSUT(cache: cache)

        #expect(await sut.favoriteCodes() == ["DEU", "FRA"])
    }

    @Test func aSavedFileThatIsNotAListOfCodesCountsAsNoFavorites() async {
        let cache = Self.temporaryCache()
        await cache.insert(Data("not codes".utf8), forKey: StandardFavoritesRepository.cacheKey)
        let sut = makeSUT(cache: cache)

        #expect(await sut.favoriteCodes().isEmpty)
    }

    // MARK: - Changes

    @Test func anAddedFavoriteIsSaved() async {
        let cache = Self.temporaryCache()
        await makeSUT(cache: cache).addFavorite(code: "DEU")

        #expect(await makeSUT(cache: cache).favoriteCodes() == ["DEU"])
    }

    @Test func aRemovedFavoriteIsSaved() async throws {
        let cache = Self.temporaryCache()
        try await cache.insert(JSONEncoder().encode(["DEU", "FRA"]), forKey: StandardFavoritesRepository.cacheKey)
        await makeSUT(cache: cache).removeFavorite(code: "DEU")

        #expect(await makeSUT(cache: cache).favoriteCodes() == ["FRA"])
    }

    @Test func addingAFavoriteKeepsTheOthers() async throws {
        let cache = Self.temporaryCache()
        try await cache.insert(JSONEncoder().encode(["FRA"]), forKey: StandardFavoritesRepository.cacheKey)
        let sut = makeSUT(cache: cache)

        await sut.addFavorite(code: "DEU")

        #expect(await sut.favoriteCodes() == ["DEU", "FRA"])
    }

    @Test func removingACountryThatIsNotAFavoriteChangesNothing() async {
        let sut = makeSUT(cache: Self.temporaryCache())

        await sut.removeFavorite(code: "DEU")

        #expect(await sut.favoriteCodes().isEmpty)
    }

    /// Two changes made one right after the other are both kept.
    @Test func changesInQuickSuccessionAreAllKept() async {
        let cache = Self.temporaryCache()
        let sut = makeSUT(cache: cache)

        async let first: Void = sut.addFavorite(code: "DEU")
        async let second: Void = sut.addFavorite(code: "FRA")
        _ = await (first, second)

        #expect(await makeSUT(cache: cache).favoriteCodes() == ["DEU", "FRA"])
    }

    // MARK: - Helpers

    private static func temporaryCache() -> StandardCache {
        StandardCache(storage: FileStorage(directory: "tests.\(UUID().uuidString)", storageDirectory: .temporary))
    }

    private func makeSUT(cache: StandardCache) -> StandardFavoritesRepository {
        DIContainer.shared.register(as: (any Cache).self, name: CountriesCacheName.favorites, override: true) { cache }
        TestDependencies.registerLogger()
        return StandardFavoritesRepository()
    }
}
