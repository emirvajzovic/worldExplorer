import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import StyleGuide
import Testing
@testable import CountriesUI

/// How the detail view model maps a country into what the screen shows.
@MainActor
@Suite(.freshContainer)
struct CountryDetailViewModelStateTests {
    // MARK: - The fixed parts

    @Test func theScreenHasWhatVoiceOverReadsForTheIndicators() {
        TestDependencies.register()
        let state = CountryDetailViewModel(code: "DEU").state

        #expect(state.loadingAccessibilityLabel == "Loading country")
        #expect(state.refreshingAccessibilityLabel == "Checking for newer details")
    }

    // MARK: - Header

    @Test func theHeaderShowsTheFlagAndBothNames() async {
        let state = await loaded(Self.country(name: "Germany", officialName: "Federal Republic of Germany"))

        #expect(state.details?.header == CountryDetailViewState.Header(
            flag: CountryDetailViewState.Flag(
                imageURL: URL(string: "https://flags.restcountries.com/v5/w640/de.png"),
                emoji: "🇩🇪"
            ),
            name: "Germany",
            officialName: "Federal Republic of Germany"
        ))
    }

    @Test func aCountryWithoutATwoLetterCodeHasOnlyItsEmoji() async {
        let state = await loaded(Self.country(alpha2Code: ""))

        #expect(state.details?.header.flag.imageURL == nil)
        #expect(state.details?.header.flag.emoji == "🇩🇪")
    }

    // MARK: - Facts

    @Test func theFactsArePopulationCapitalsRegionAndSubregionInThatOrder() async {
        let state = await loaded(Self.country())

        #expect(state.details?.facts.map(\.id) == ["population", "capitals", "region", "subregion"])
        #expect(state.details?.facts.map(\.icon) == [.people, .capital, .globe, .pin])
        #expect(state.details?.facts.map(\.label) == ["Population", "Capital", "Region", "Subregion"])
    }

    /// The short form leaves digits out, so the whole number is under it.
    /// Both are formatted for the region, so the test compares their shapes.
    @Test func aLargePopulationIsShortWithTheWholeNumberUnderIt() async throws {
        let state = await loaded(Self.country(population: 83_240_525))
        let population = try #require(state.fact("population"))
        let detail = try #require(population.detail)

        #expect(detail == 83_240_525.formatted())
        #expect(population.value.count < detail.count)
    }

    @Test func aSmallPopulationIsTheWholeNumberAlone() async {
        let state = await loaded(Self.country(population: 800))

        #expect(state.fact("population")?.value == "800")
        #expect(state.fact("population")?.detail == nil)
    }

    @Test func oneCapitalIsUnderCapital() async {
        let state = await loaded(Self.country(capitals: ["Berlin"]))

        #expect(state.fact("capitals")?.label == "Capital")
        #expect(state.fact("capitals")?.value == "Berlin")
    }

    @Test func severalCapitalsAreListedUnderCapitals() async {
        let capitals = ["Pretoria", "Bloemfontein", "Cape Town"]
        let state = await loaded(Self.country(capitals: capitals))

        #expect(state.fact("capitals")?.label == "Capitals")
        #expect(state.fact("capitals")?.value == capitals.formatted(.list(type: .and, width: .narrow)))
    }

    @Test func aFactTheServerDoesNotGiveIsNotAvailable() async {
        let state = await loaded(Self.country(region: "", subregion: nil, capitals: []))

        #expect(state.fact("capitals")?.label == "Capital")
        #expect(state.fact("capitals")?.value == "Not available")
        #expect(state.fact("region")?.value == "Not available")
        #expect(state.fact("subregion")?.value == "Not available")
    }

    @Test func theRegionAndSubregionAreShownAsDelivered() async {
        let state = await loaded(Self.country(region: "Europe", subregion: "Western Europe"))

        #expect(state.fact("region")?.value == "Europe")
        #expect(state.fact("subregion")?.value == "Western Europe")
    }

    // MARK: - Currencies

    @Test func aCurrencyShowsItsSymbolNameAndCode() async {
        let state = await loaded(Self.country(currencies: [Currency(code: "EUR", name: "Euro", symbol: "€")]))

        #expect(state.details?.currencies.title == "Currency")
        #expect(state.details?.currencies.items == [
            CountryDetailViewState.Currency(symbol: "€", name: "Euro", code: "EUR", position: .only),
        ])
        #expect(state.details?.currencies.note == nil)
    }

    @Test func aCurrencyWithoutASymbolShowsItsCodeInTheBadge() async {
        let state = await loaded(Self.country(currencies: [
            Currency(code: "CHF", name: "Swiss franc", symbol: nil),
            Currency(code: "XXX", name: "Blank", symbol: "  "),
        ]))

        #expect(state.details?.currencies.items.map(\.symbol) == ["CHF", "XXX"])
    }

    @Test func severalCurrenciesShareOneCard() async {
        let state = await loaded(Self.country(currencies: [
            Currency(code: "BTN", name: "Bhutanese ngultrum", symbol: "Nu."),
            Currency(code: "INR", name: "Indian rupee", symbol: "₹"),
        ]))

        #expect(state.details?.currencies.title == "Currencies")
        #expect(state.details?.currencies.items.map(\.position) == [.first, .last])
    }

    @Test func noCurrencyIsNotAvailable() async {
        let state = await loaded(Self.country(currencies: []))

        #expect(state.details?.currencies.items.isEmpty == true)
        #expect(state.details?.currencies.note == "Not available")
    }

    // MARK: - Languages

    @Test func theLanguagesAreShownAsDeliveredInTheirOrder() async {
        let languages = ["French", "Swiss German", "Italian", "Romansh"]
        let state = await loaded(Self.country(languages: languages))

        #expect(state.details?.languages.title == "Languages")
        #expect(state.details?.languages.items == languages)
        #expect(state.details?.languages.note == nil)
    }

    @Test func oneLanguageIsUnderLanguage() async {
        let state = await loaded(Self.country(languages: ["German"]))

        #expect(state.details?.languages.title == "Language")
    }

    @Test func noLanguageIsNotAvailable() async {
        let state = await loaded(Self.country(languages: []))

        #expect(state.details?.languages.note == "Not available")
    }

    // MARK: - Borders

    /// Accents and case do not count in the order.
    @Test func theBordersAreInAlphabeticalOrder() async {
        let state = await loaded(
            Self.country(borderCodes: ["FRA", "ALB", "ALA"]),
            saved: [.france, .albania, .aland]
        )

        #expect(state.borderNames == ["Åland Islands", "Albania", "France"])
        #expect(state.details?.borders.items.map(\.position) == [.first, .middle, .last])
    }

    @Test func theBordersTitleCountsThem() async {
        let state = await loaded(Self.country(borderCodes: ["FRA", "ALB"]), saved: [.france, .albania])

        #expect(state.details?.borders.title == "Bordering Countries · 2")
        #expect(state.details?.borders.note == nil)
    }

    @Test func aBorderLeadsToItsCountryWithItsSmallFlag() async {
        let state = await loaded(Self.country(borderCodes: ["FRA"]), saved: [.france])

        #expect(state.details?.borders.items == [
            CountryDetailViewState.Border(
                code: "FRA",
                name: "France",
                flag: CountryDetailViewState.Flag(
                    imageURL: URL(string: "https://flags.restcountries.com/v5/w160/fr.png"),
                    emoji: "🇫🇷"
                ),
                position: .only
            ),
        ])
    }

    @Test func aBorderTheListDoesNotHoldIsShownByItsCode() async {
        let state = await loaded(Self.country(borderCodes: ["XKX", "FRA"]), saved: [.france])

        #expect(state.borderNames == ["France", "XKX"])
        #expect(state.details?.borders.items.last?.code == "XKX")
        #expect(state.details?.borders.items.last?.flag == CountryDetailViewState.Flag(imageURL: nil, emoji: ""))
    }

    @Test func aCountryWithoutLandBordersSaysSo() async {
        let state = await loaded(Self.country(borderCodes: []))

        #expect(state.details?.borders.items.isEmpty == true)
        #expect(state.details?.borders.note == "No land borders")
    }

    // MARK: - Helpers

    /// The state once the server gave the country, with the countries the
    /// device holds.
    private func loaded(_ country: Country, saved: [Country] = []) async -> CountryDetailViewState {
        let snapshot = CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: saved)
        let repository = StubCountryRepository(cached: snapshot)
        await repository.setCountry(.success(country), for: country.code)
        TestDependencies.register(repository: repository)

        let sut = CountryDetailViewModel(code: country.code)
        await sut.load()
        return sut.state
    }

    private static func country(
        name: String = "Germany",
        officialName: String = "Federal Republic of Germany",
        alpha2Code: String = "DE",
        region: String = "Europe",
        subregion: String? = "Western Europe",
        population: Int = 800,
        capitals: [String] = ["Berlin"],
        currencies: [Currency] = [],
        languages: [String] = [],
        borderCodes: [String] = []
    ) -> Country {
        Country(
            code: "DEU",
            alpha2Code: alpha2Code,
            commonName: name,
            officialName: officialName,
            flagEmoji: "🇩🇪",
            region: region,
            subregion: subregion,
            population: population,
            capitals: capitals,
            currencies: currencies,
            languages: languages,
            borderCodes: borderCodes
        )
    }
}
