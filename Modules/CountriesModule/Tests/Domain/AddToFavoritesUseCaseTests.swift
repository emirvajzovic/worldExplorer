import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct AddToFavoritesUseCaseTests {
    @Test func marksTheCountryAsAFavorite() async {
        let repository = StubFavoritesRepository(codes: ["FRA"])
        let sut = makeSUT(repository)

        await sut.execute(code: "DEU")

        #expect(await repository.favoriteCodes() == ["DEU", "FRA"])
    }

    @Test func aFavoriteStaysOne() async {
        let repository = StubFavoritesRepository(codes: ["DEU"])
        let sut = makeSUT(repository)

        await sut.execute(code: "DEU")

        #expect(await repository.favoriteCodes() == ["DEU"])
    }

    private func makeSUT(_ repository: StubFavoritesRepository) -> StandardAddToFavoritesUseCase {
        DIContainer.shared.register(as: (any FavoritesRepository).self) { repository }
        TestDependencies.registerLogger()
        return StandardAddToFavoritesUseCase()
    }
}
