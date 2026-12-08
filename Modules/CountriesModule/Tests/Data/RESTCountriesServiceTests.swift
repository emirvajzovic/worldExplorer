import CountriesDomain
import DI
import DITestSupport
import Foundation
import Networking
import Testing
@testable import CountriesData

@Suite(.freshContainer)
struct RESTCountriesServiceTests {
    @Test func asksForTheFirstHundredWithTheProjection() async throws {
        let provider = ScriptedNetworkProvider(pages: [CountryDTOTests.page(objects: [CountryDTOTests.canada], more: false)])
        let sut = makeSUT(provider)

        _ = try await sut.fetchCountriesPage(offset: 0)

        #expect(await provider.calls == [ScriptedNetworkProvider.Call(
            url: "https://api.restcountries.com/countries/v5",
            headers: nil,
            queryParameters: ["limit": "100", "offset": "0", "response_fields": RESTCountriesService.projection]
        )])
    }

    @Test func theProjectionListsTheFieldsTheAppReads() {
        #expect(RESTCountriesService.projection ==
            "names.common,names.official,codes.alpha_2,codes.alpha_3,flag.emoji,region,subregion,population,capitals,currencies,languages,borders")
    }

    @Test func aPageIsAskedForByItsOffset() async throws {
        let provider = ScriptedNetworkProvider(pages: [CountryDTOTests.page(objects: [CountryDTOTests.canada], more: false)])
        let sut = makeSUT(provider)

        _ = try await sut.fetchCountriesPage(offset: 100)

        #expect(await provider.calls.map { $0.queryParameters?["offset"] } == ["100"])
    }

    @Test func aPageIsOneRequestAndSaysWhetherTheServerHasMore() async throws {
        let provider = ScriptedNetworkProvider(pages: [
            CountryDTOTests.page(objects: [CountryDTOTests.afghanistan], more: true),
            CountryDTOTests.page(objects: [CountryDTOTests.canada], more: false),
        ])
        let sut = makeSUT(provider)

        let first = try await sut.fetchCountriesPage(offset: 0)
        #expect(first.countries.map(\.code) == ["AFG"])
        #expect(first.hasMore)
        #expect(await provider.calls.count == 1)

        let second = try await sut.fetchCountriesPage(offset: 100)
        #expect(second.countries.map(\.code) == ["CAN"])
        #expect(!second.hasMore)
    }

    @Test func anEmptyPageIsTheLastEvenIfTheServerSaysMore() async throws {
        let provider = ScriptedNetworkProvider(pages: [CountryDTOTests.page(objects: [], more: true)])
        let sut = makeSUT(provider)

        let page = try await sut.fetchCountriesPage(offset: 0)

        #expect(page == CountriesPage(countries: [], hasMore: false))
    }

    @Test func aBodyThatIsNotAPageIsAnInvalidResponse() async {
        let provider = ScriptedNetworkProvider(pages: [#"{"success":false,"data":null}"#])
        let sut = makeSUT(provider)

        #expect(await failure(of: sut)?.reason == .invalidResponse)
    }

    @Test func aFailureOfTheNetworkIsMapped() async {
        let provider = ScriptedNetworkProvider([.failure(URLError(.notConnectedToInternet))])
        let sut = makeSUT(provider)

        #expect(await failure(of: sut)?.reason == .offline)
    }

    @Test func aRejectedKeyIsMapped() async {
        let provider = ScriptedNetworkProvider([.failure(NetworkError.serverError(statusCode: 401))])
        let sut = makeSUT(provider)

        #expect(await failure(of: sut) == CountriesError(reason: .unauthorized, detail: "HTTP 401"))
    }

    @Test func aCancelledRequestStaysACancellation() async {
        let provider = ScriptedNetworkProvider([.failure(URLError(.cancelled))])
        let sut = makeSUT(provider)

        await #expect(throws: CancellationError.self) { try await sut.fetchCountriesPage(offset: 0) }
    }

    // MARK: - Search

    @Test func aSearchAsksForTheTextInTheCommonNameOnly() async throws {
        let provider = ScriptedNetworkProvider(pages: [CountryDTOTests.page(objects: [CountryDTOTests.canada], more: false)])
        let sut = makeSUT(provider)

        let countries = try await sut.searchCountries(named: "can")

        #expect(countries.map(\.code) == ["CAN"])
        #expect(await provider.calls == [ScriptedNetworkProvider.Call(
            url: "https://api.restcountries.com/countries/v5/names.common",
            headers: nil,
            queryParameters: ["q": "can", "limit": "100", "offset": "0", "response_fields": RESTCountriesService.projection]
        )])
    }

    @Test func aSearchFollowsThePagesWhileTheServerHasMore() async throws {
        let provider = ScriptedNetworkProvider(pages: [
            CountryDTOTests.page(objects: [CountryDTOTests.afghanistan], more: true),
            CountryDTOTests.page(objects: [CountryDTOTests.canada], more: false),
        ])
        let sut = makeSUT(provider)

        let countries = try await sut.searchCountries(named: "a")

        #expect(countries.map(\.code) == ["AFG", "CAN"])
        #expect(await provider.calls.map { $0.queryParameters?["offset"] } == ["0", "100"])
        #expect(await provider.calls.map { $0.queryParameters?["q"] } == ["a", "a"])
    }

    @Test func aSearchStopsAtAnEmptyPageEvenIfTheServerSaysMore() async throws {
        let provider = ScriptedNetworkProvider(pages: [
            CountryDTOTests.page(objects: [CountryDTOTests.canada], more: true),
            CountryDTOTests.page(objects: [], more: true),
            CountryDTOTests.page(objects: [CountryDTOTests.afghanistan], more: false),
        ])
        let sut = makeSUT(provider)

        let countries = try await sut.searchCountries(named: "a")

        #expect(countries.map(\.code) == ["CAN"])
        #expect(await provider.calls.count == 2)
    }

    @Test func aSearchThatFindsNothingIsAnAnswer() async throws {
        let provider = ScriptedNetworkProvider(pages: [CountryDTOTests.page(objects: [], more: false)])
        let sut = makeSUT(provider)

        #expect(try await sut.searchCountries(named: "zzz").isEmpty)
    }

    @Test func aFailedSearchIsMapped() async {
        let provider = ScriptedNetworkProvider([.failure(URLError(.notConnectedToInternet))])
        let sut = makeSUT(provider)

        do {
            _ = try await sut.searchCountries(named: "can")
            Issue.record("Expected the search to fail")
        } catch {
            #expect((error as? CountriesError)?.reason == .offline)
        }
    }

    // MARK: - Helpers

    private func makeSUT(_ provider: ScriptedNetworkProvider) -> RESTCountriesService {
        DIContainer.shared.register(as: (any NetworkProvider).self) { provider }
        return RESTCountriesService()
    }

    private func failure(of sut: RESTCountriesService) async -> CountriesError? {
        do {
            _ = try await sut.fetchCountriesPage(offset: 0)
            return nil
        } catch {
            return error as? CountriesError
        }
    }
}
