import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct RemoveFromFavoritesUseCaseTests {
    @Test func takesTheCountryOutOfTheFavorites() async {
        let repository = StubFavoritesRepository(codes: ["DEU", "FRA"])
        let sut = makeSUT(repository)

        await sut.execute(code: "DEU")

        #expect(await repository.favoriteCodes() == ["FRA"])
    }

    @Test func aCountryThatIsNotAFavoriteChangesNothing() async {
        let repository = StubFavoritesRepository(codes: ["FRA"])
        let sut = makeSUT(repository)

        await sut.execute(code: "DEU")

        #expect(await repository.favoriteCodes() == ["FRA"])
    }

    private func makeSUT(_ repository: StubFavoritesRepository) -> StandardRemoveFromFavoritesUseCase {
        DIContainer.shared.register(as: (any FavoritesRepository).self) { repository }
        TestDependencies.registerLogger()
        return StandardRemoveFromFavoritesUseCase()
    }
}
