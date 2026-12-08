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

    /// The list the device holds is not searched here: a failure is the
    /// answer, offline too.
    @Test(arguments: [CountriesError.server, .offline])
    func aFailureIsPassedOn(error: CountriesError) async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setSearch(.failure(error), for: "ger")
        let sut = makeSUT(repository)

        await #expect(throws: error) {
            try await sut.execute(named: "ger")
        }
    }

    private static let saved = CountrySnapshot(
        fetchedAt: StubCountryRepository.refreshDate,
        countries: [.canada, .germany, .niger]
    )

    private func makeSUT(_ repository: StubCountryRepository) -> StandardSearchCountriesUseCase {
        DIContainer.shared.register(as: (any CountryRepository).self) { repository }
        TestDependencies.registerLogger()
        return StandardSearchCountriesUseCase()
    }
}
