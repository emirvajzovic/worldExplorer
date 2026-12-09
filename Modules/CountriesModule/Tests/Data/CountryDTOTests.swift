import CountriesDomain
import Foundation
import Testing
@testable import CountriesData

struct CountryDTOTests {
    // MARK: - Page

    @Test func decodesAPageOfCountries() throws {
        let page = try decode(Self.page(objects: [Self.afghanistan, Self.canada], more: true))

        #expect(page.objects.count == 2)
        #expect(page.hasMore)
    }

    @Test func missingMoreFlagMeansNoMorePages() throws {
        let page = try decode(#"{"data":{"objects":[],"meta":{"total":1}}}"#)
        #expect(!page.hasMore)
    }

    @Test func missingMetaMeansNoMorePages() throws {
        let page = try decode(#"{"data":{"objects":[]}}"#)
        #expect(!page.hasMore)
    }

    @Test func anElementThatIsNotACountryIsSkipped() throws {
        let page = try decode(Self.page(objects: [#""not a country""#, Self.canada, #"{"population":"many"}"#], more: false))
        #expect(page.objects.compactMap { $0.toDomain()?.code } == ["CAN"])
    }

    /// The retired API versions answer 200 with this body; it must not pass for an empty list.
    @Test func theRetiredVersionsAnswerIsNotAPage() {
        let body = #"{"success":false,"data":null,"errors":[{"message":"deprecated","code":"countries.version_deprecated"}]}"#
        #expect(throws: (any Error).self) { try decode(body) }
    }

    // MARK: - The page the app works with

    @Test func aPageGivesItsCountriesAndWhetherTheServerHasMore() throws {
        let page = try decode(Self.page(objects: [Self.afghanistan, Self.canada], more: true)).toPage()

        #expect(page.countries.map(\.code) == ["AFG", "CAN"])
        #expect(page.hasMore)
    }

    @Test func aRecordThatIsNotACountryIsLeftOutOfThePage() throws {
        let page = try decode(Self.page(objects: [#"{"names":{"common":"No code"}}"#, Self.canada], more: false)).toPage()

        #expect(page.countries.map(\.code) == ["CAN"])
        #expect(!page.hasMore)
    }

    @Test func anEmptyPageIsTheLastEvenIfTheServerSaysMore() throws {
        let page = try decode(Self.page(objects: [], more: true)).toPage()

        #expect(page == CountriesPage(countries: [], receivedCount: 0, hasMore: false))
    }

    /// The server sent records, so the list goes on after them: ending it
    /// here would pass the pages before this one off as the whole list.
    @Test func aPageOfRecordsThatCannotBeReadIsNotTheLastWhenTheServerSaysMore() throws {
        let page = try decode(Self.page(objects: [#""not a country""#, #"{"population":"many"}"#], more: true)).toPage()

        #expect(page == CountriesPage(countries: [], receivedCount: 2, hasMore: true))
    }

    /// The next page starts after everything the server sent, usable or not.
    @Test func aPageCountsEveryRecordTheServerSent() throws {
        let objects = [#""not a country""#, #"{"names":{"common":"No code"}}"#, Self.canada]
        let page = try decode(Self.page(objects: objects, more: true)).toPage()

        #expect(page.countries.map(\.code) == ["CAN"])
        #expect(page.receivedCount == 3)
    }

    // MARK: - Country

    @Test func mapsEveryFieldTheAppReads() throws {
        let country = try #require(try decode(Self.page(objects: [Self.afghanistan], more: false)).objects.first?.toDomain())

        #expect(country == Country(
            code: "AFG",
            alpha2Code: "AF",
            commonName: "Afghanistan",
            officialName: "Islamic Republic of Afghanistan",
            flagEmoji: "🇦🇫",
            region: "Asia",
            subregion: "Southern Asia",
            population: 43_844_000,
            capitals: ["Kabul"],
            currencies: [Currency(code: "AFN", name: "Afghan afghani", symbol: "؋")],
            languages: ["Dari", "Pashto"],
            borderCodes: ["IRN", "PAK"]
        ))
    }

    @Test func normalizesCodesToUppercase() throws {
        let json = #"{"names":{"common":"Canada"},"codes":{"alpha_2":"ca","alpha_3":"can"},"borders":["usa"]}"#
        let country = try #require(try decode(Self.page(objects: [json], more: false)).objects.first?.toDomain())

        #expect(country.code == "CAN")
        #expect(country.alpha2Code == "CA")
        #expect(country.borderCodes == ["USA"])
    }

    @Test func fillsInWhatTheServerLeftOut() throws {
        let json = #"{"names":{"common":"Antarctica"},"codes":{"alpha_3":"ATA"},"subregion":""}"#
        let country = try #require(try decode(Self.page(objects: [json], more: false)).objects.first?.toDomain())

        #expect(country.officialName == "Antarctica")
        #expect(country.alpha2Code == "")
        #expect(country.flagEmoji == "")
        #expect(country.region == "")
        #expect(country.subregion == nil)
        #expect(country.population == 0)
        #expect(country.capitals.isEmpty)
        #expect(country.currencies.isEmpty)
        #expect(country.languages.isEmpty)
        #expect(country.borderCodes.isEmpty)
    }

    @Test func skipsACurrencyWithoutCodeOrName() throws {
        let json = #"{"names":{"common":"X"},"codes":{"alpha_3":"XXX"},"currencies":[{"code":"EUR","name":"Euro","symbol":null},{"name":"No code"},{"code":"NON"}]}"#
        let country = try #require(try decode(Self.page(objects: [json], more: false)).objects.first?.toDomain())

        #expect(country.currencies == [Currency(code: "EUR", name: "Euro", symbol: nil)])
    }

    @Test(arguments: [
        #"{"names":{"common":"No code"}}"#,
        #"{"names":{"common":"Blank code"},"codes":{"alpha_3":"  "}}"#,
        #"{"codes":{"alpha_3":"NON"}}"#,
        #"{"names":{"common":""},"codes":{"alpha_3":"EMP"}}"#,
    ])
    func aRecordWithoutCodeOrNameIsDropped(json: String) throws {
        let record = try #require(try decode(Self.page(objects: [json], more: false)).objects.first)
        #expect(record.toDomain() == nil)
    }

    // MARK: - Helpers

    private func decode(_ json: String) throws -> CountryPageDTO {
        try JSONDecoder().decode(CountryPageDTO.self, from: Data(json.utf8))
    }

    static func page(objects: [String], more: Bool) -> String {
        #"{"data":{"objects":["# + objects.joined(separator: ",") + #"],"meta":{"total":254,"more":"# + "\(more)" + "}}}"
    }

    /// The shape the service returned for the app's projection on 2026-12-07, shortened.
    static let afghanistan = #"""
    {"names":{"common":"Afghanistan","official":"Islamic Republic of Afghanistan"},"codes":{"alpha_2":"AF","alpha_3":"AFG"},
     "capitals":[{"attributes":{"primary":true},"coordinates":{"lat":34.52,"lng":69.18},"name":"Kabul"}],
     "flag":{"emoji":"🇦🇫"},"region":"Asia","subregion":"Southern Asia","borders":["IRN","PAK"],
     "currencies":[{"code":"AFN","name":"Afghan afghani","symbol":"؋"}],
     "languages":[{"bcp47":"prs","iso639_1":"","name":"Dari","native_name":"دری"},{"bcp47":"ps","name":"Pashto","native_name":"پښتو"}],
     "population":43844000,"_meta":{"lastUpdatedTimestamp":1788724017}}
    """#

    static let canada = #"{"names":{"common":"Canada","official":"Canada"},"codes":{"alpha_2":"CA","alpha_3":"CAN"},"flag":{"emoji":"🇨🇦"},"region":"Americas","population":41798407}"#
}
