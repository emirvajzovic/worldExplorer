import CountriesDomain
import CountriesTestSupport
import Database
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesData

@Suite(.freshContainer)
struct SwiftDataCountriesStoreTests {
    static let fetchedAt = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func nothingIsSavedAtFirst() async {
        let sut = makeSUT()

        #expect(await sut.savedSnapshot() == nil)
    }

    @Test func aSavedListComesBackAsItWas() async {
        let sut = makeSUT()
        let snapshot = CountrySnapshot(fetchedAt: Self.fetchedAt, countries: [.germany, .afghanistan, .france])

        await sut.save(snapshot)

        #expect(await sut.savedSnapshot() == snapshot)
    }

    @Test func everyFieldOfACountryIsSaved() async {
        let sut = makeSUT()
        let country = Country(
            code: "CHE",
            alpha2Code: "CH",
            commonName: "Switzerland",
            officialName: "Swiss Confederation",
            flagEmoji: "🇨🇭",
            region: "Europe",
            subregion: "Western Europe",
            population: 8_654_622,
            capitals: ["Bern"],
            currencies: [Currency(code: "CHF", name: "Swiss franc", symbol: "Fr.")],
            languages: ["French", "German", "Italian", "Romansh"],
            borderCodes: ["AUT", "FRA", "ITA", "LIE", "DEU"]
        )

        await sut.save(CountrySnapshot(fetchedAt: Self.fetchedAt, countries: [country]))

        #expect(await sut.savedSnapshot()?.countries == [country])
    }

    @Test func anEmptyListIsStillASavedList() async {
        let sut = makeSUT()
        let snapshot = CountrySnapshot(fetchedAt: Self.fetchedAt, countries: [])

        await sut.save(snapshot)

        #expect(await sut.savedSnapshot() == snapshot)
    }

    @Test func savingAgainReplacesTheListItsOrderAndItsTime() async {
        let sut = makeSUT()
        let renamed = Country.fixture("DEU", name: "Deutschland")
        await sut.save(CountrySnapshot(fetchedAt: Self.fetchedAt, countries: [.germany, .france, .canada]))
        let later = CountrySnapshot(fetchedAt: Self.fetchedAt + 60, countries: [.canada, renamed, .niger])

        await sut.save(later)

        #expect(await sut.savedSnapshot() == later)
    }

    @Test func aSecondStoreOverTheSameDatabaseSeesTheList() async {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let snapshot = CountrySnapshot(fetchedAt: Self.fetchedAt, countries: [.germany])
        await makeSUT(database: database).save(snapshot)

        let second = makeSUT(database: database)

        #expect(await second.savedSnapshot() == snapshot)
    }

    // MARK: - Helpers

    private func makeSUT(
        database: any DatabaseProvider = CountriesDatabase.makeProvider(storage: .memory)
    ) -> SwiftDataCountriesStore {
        DIContainer.shared.register(as: (any DatabaseProvider).self, name: CountriesDatabase.name, override: true) {
            database
        }
        return SwiftDataCountriesStore()
    }
}
