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
