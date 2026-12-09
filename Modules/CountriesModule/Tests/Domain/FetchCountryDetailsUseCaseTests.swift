import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing

@Suite(.freshContainer)
struct FetchCountryDetailsUseCaseTests {
    static let germany = Country.fixture(
        "DEU", name: "Germany", alpha2Code: "DE", flagEmoji: "🇩🇪", borderCodes: ["FRA", "AUT"]
    )
    static let freshGermany = Country.fixture(
        "DEU", name: "Germany", officialName: "Federal Republic of Germany", alpha2Code: "DE", borderCodes: ["FRA", "AUT"]
    )

    // MARK: - Answers

    @Test func reportsTheSavedCountryThenTheServers() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.germany, .france]))
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [
            .saved(CountryDetails(country: Self.germany, neighbors: [.france])),
            .fresh(CountryDetails(country: Self.freshGermany, neighbors: [.france])),
        ])
        #expect(error == nil)
    }

    @Test func reportsOnlyTheServersCountryWhenTheListDoesNotHoldIt() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.success(Self.germany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.fresh(CountryDetails(country: Self.germany, neighbors: []))])
        #expect(error == nil)
    }

    /// A valid list in the cache is the answer: the server is not asked.
    @Test func aValidListThatHoldsTheCountryIsTheWholeAnswer() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.germany, .france]), isValid: true)
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.valid(CountryDetails(country: Self.germany, neighbors: [.france]))])
        #expect(error == nil)
        #expect(await repository.requestedCodes.isEmpty)
    }

    /// The country is not in the cache, so it is fetched.
    @Test func aValidListWithoutTheCountryAsksTheServer() async {
        let repository = StubCountryRepository(cached: Self.saved([.france]), isValid: true)
        await repository.setCountry(.success(Self.germany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, _) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.fresh(CountryDetails(country: Self.germany, neighbors: [.france]))])
        #expect(await repository.requestedCodes == ["DEU"])
    }

    /// A list that is not valid (expired, or the database's) is shown, and the
    /// server is asked.
    @Test func aListThatIsNotValidIsShownWhileTheServerIsAsked() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.germany]), isValid: false)
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, _) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [
            .saved(CountryDetails(country: Self.germany, neighbors: [])),
            .fresh(CountryDetails(country: Self.freshGermany, neighbors: [])),
        ])
        #expect(await repository.requestedCodes == ["DEU"])
    }

    // MARK: - Neighbors

    @Test func neighborsAreTheSavedCountriesInTheOrderOfTheCodes() async {
        let country = Country.fixture("DEU", name: "Germany", borderCodes: ["FRA", "AFG", "ALB"])
        let repository = StubCountryRepository(cached: Self.saved([.albania, .germany, .france, .afghanistan]))
        await repository.setCountry(.success(country), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, _) = await collect(sut.execute(code: "DEU"))

        #expect(updates.last == .fresh(CountryDetails(country: country, neighbors: [.france, .afghanistan, .albania])))
    }

    @Test func aBorderCodeTheListDoesNotHoldHasNoNeighbor() async {
        let repository = StubCountryRepository(cached: Self.saved([.france]))
        await repository.setCountry(.success(Self.germany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, _) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.fresh(CountryDetails(country: Self.germany, neighbors: [.france]))])
    }

    /// The server's record says which codes are the borders; the list says who they are.
    @Test func theNeighborsOfTheServersCountryFollowItsBorders() async {
        let saved = Country.fixture("DEU", name: "Germany", borderCodes: [])
        let repository = StubCountryRepository(cached: Self.saved([saved, .france]))
        await repository.setCountry(.success(Self.germany), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, _) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [
            .saved(CountryDetails(country: saved, neighbors: [])),
            .fresh(CountryDetails(country: Self.germany, neighbors: [.france])),
        ])
    }

    // MARK: - Failures

    @Test func reportsAServerFailureNextToTheSavedCountry() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.germany]))
        await repository.setCountry(.failure(.offline), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.saved(CountryDetails(country: Self.germany, neighbors: [])), .refreshFailed(.offline)])
        #expect(error == nil)
    }

    @Test func throwsTheServerFailureWhenTheListDoesNotHoldTheCountry() async {
        let repository = StubCountryRepository(cached: Self.saved([.france]))
        await repository.setCountry(.failure(.unauthorized), for: "DEU")
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates.isEmpty)
        #expect(error == .unauthorized)
    }

    @Test func throwsNotFoundWhenNeitherTheListNorTheServerHasTheCountry() async {
        let repository = StubCountryRepository(cached: Self.saved([.france]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "XXX"))

        #expect(updates.isEmpty)
        #expect(error?.reason == .notFound)
    }

    /// The saved country is still something to show.
    @Test func theSavedCountryIsTheWholeAnswerWhenTheServerDoesNotHaveIt() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.germany]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(code: "DEU"))

        #expect(updates == [.saved(CountryDetails(country: Self.germany, neighbors: []))])
        #expect(error == nil)
    }

    // MARK: - Helpers

    private func makeSUT(_ repository: StubCountryRepository) -> StandardFetchCountryDetailsUseCase {
        DIContainer.shared.register(as: (any CountryRepository).self) { repository }
        TestDependencies.registerLogger()
        return StandardFetchCountryDetailsUseCase()
    }

    private static func saved(_ countries: [Country]) -> CountrySnapshot {
        CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: countries)
    }

    private func collect(
        _ stream: AsyncThrowingStream<CountryDetailsUpdate, any Error>
    ) async -> (updates: [CountryDetailsUpdate], error: CountriesError?) {
        var updates: [CountryDetailsUpdate] = []
        do {
            for try await update in stream {
                updates.append(update)
            }
            return (updates, nil)
        } catch {
            return (updates, error as? CountriesError)
        }
    }
}
