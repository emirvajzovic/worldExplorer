import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct FetchFavoritesUseCaseTests {
    @Test func returnsTheSavedCodes() async {
        let repository = StubFavoritesRepository(codes: ["DEU", "FRA"])
        DIContainer.shared.register(as: (any FavoritesRepository).self) { repository }
        TestDependencies.registerLogger()
        let sut = StandardFetchFavoritesUseCase()

        #expect(await sut.execute() == ["DEU", "FRA"])
    }

    @Test func returnsNothingWhenNothingIsSaved() async {
        let repository = StubFavoritesRepository()
        DIContainer.shared.register(as: (any FavoritesRepository).self) { repository }
        TestDependencies.registerLogger()
        let sut = StandardFetchFavoritesUseCase()

        #expect(await sut.execute().isEmpty)
    }
}
