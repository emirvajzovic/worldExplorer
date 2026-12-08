import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct SearchCountriesUseCaseTests {
    @Test func returnsTheCountriesTheServerFound() async throws {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.niger, .germany]), for: "ger")
        let sut = makeSUT(repository)

        #expect(try await sut.execute(named: "ger") == [.niger, .germany])
    }

    @Test func asksForTheTextWithoutTheSpaceAroundIt() async throws {
        let repository = StubCountryRepository()
        let sut = makeSUT(repository)

        _ = try await sut.execute(named: "  south africa \n")

        #expect(await repository.searchQueries == ["south africa"])
    }

    @Test(arguments: ["", "   ", "\n"])
    func blankTextFindsNothingAndAsksNoOne(query: String) async throws {
        let repository = StubCountryRepository()
        let sut = makeSUT(repository)

        #expect(try await sut.execute(named: query).isEmpty)
        #expect(await repository.searchQueries.isEmpty)
    }

    @Test func aFailureIsPassedOn() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.offline), for: "ger")
        let sut = makeSUT(repository)

        await #expect(throws: CountriesError.offline) {
            try await sut.execute(named: "ger")
        }
    }

    private func makeSUT(_ repository: StubCountryRepository) -> StandardSearchCountriesUseCase {
        DIContainer.shared.register(as: (any CountryRepository).self) { repository }
        return StandardSearchCountriesUseCase()
    }
}
