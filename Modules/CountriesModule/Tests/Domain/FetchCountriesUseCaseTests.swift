import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing

@Suite(.freshContainer)
struct FetchCountriesUseCaseTests {
    static let saved = CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: [.germany])

    @Test func reportsTheSavedListThenTheNetworks() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.success([.germany, .france]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.saved(Self.saved), .fresh(Self.fresh([.germany, .france]))])
        #expect(error == nil)
    }

    @Test func reportsOnlyTheNetworksListWhenNothingIsSaved() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.fresh(Self.fresh([.germany]))])
        #expect(error == nil)
    }

    @Test func asksTheNetworkWhenTheListIsNotValid() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.success([.germany]))
        let sut = makeSUT(repository)

        _ = await collect(sut.execute())

        #expect(await repository.refreshCallCount == 1)
    }

    @Test func aValidListIsTheWholeAnswer() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.success([.germany, .france]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.saved(Self.saved)])
        #expect(error == nil)
        #expect(await repository.refreshCallCount == 0)
    }

    // MARK: - Forced refresh

    /// A forced refresh asks the network whatever the device holds.
    @Test func aForcedRefreshAsksTheNetworkEvenWhenTheListIsValid() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.success([.germany, .france]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(forcingRefresh: true))

        #expect(updates == [.saved(Self.saved), .fresh(Self.fresh([.germany, .france]))])
        #expect(error == nil)
        #expect(await repository.refreshCallCount == 1)
    }

    @Test func aForcedRefreshThatFailsIsReportedNextToTheValidList() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.failure(.offline))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute(forcingRefresh: true))

        #expect(updates == [.saved(Self.saved), .refreshFailed(.offline)])
        #expect(error == nil)
    }

    // MARK: - Failure

    @Test func reportsANetworkFailureWhenAListIsSaved() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.failure(.offline))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.saved(Self.saved), .refreshFailed(.offline)])
        #expect(error == nil)
    }

    @Test func throwsTheNetworkFailureWhenNothingIsSaved() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.unauthorized))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates.isEmpty)
        #expect(error == .unauthorized)
    }

    @Test func anEmptyListFromTheNetworkIsStillAnAnswer() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([]))
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.fresh(Self.fresh([]))])
        #expect(error == nil)
    }

    // MARK: - Pages

    @Test func reportsTheListAfterEveryPage() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany], [.france]])
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.fresh(Self.fresh([.germany])), .fresh(Self.fresh([.germany, .france]))])
        #expect(error == nil)
    }

    /// The pages that arrived are a list to show, so the failure is reported next to it.
    @Test func reportsAFailureAfterAPageEvenWhenNothingWasSaved() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany]], thenFailing: .offline)
        let sut = makeSUT(repository)

        let (updates, error) = await collect(sut.execute())

        #expect(updates == [.fresh(Self.fresh([.germany])), .refreshFailed(.offline)])
        #expect(error == nil)
    }

    // MARK: - Helpers

    private func makeSUT(_ repository: StubCountryRepository) -> StandardFetchCountriesUseCase {
        DIContainer.shared.register(as: (any CountryRepository).self) { repository }
        TestDependencies.registerLogger()
        return StandardFetchCountriesUseCase()
    }

    private static func fresh(_ countries: [Country]) -> CountrySnapshot {
        CountrySnapshot(fetchedAt: StubCountryRepository.refreshDate, countries: countries)
    }

    private func collect(
        _ stream: AsyncThrowingStream<CountriesUpdate, any Error>
    ) async -> (updates: [CountriesUpdate], error: CountriesError?) {
        var updates: [CountriesUpdate] = []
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
