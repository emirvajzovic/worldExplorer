import Foundation
import Networking
import Testing
@testable import CountriesData

struct CountriesAPITests {
    // MARK: - The list

    @Test func theListIsReadFromTheVersionedCollection() {
        let request = CountriesAPI.fetchCountries(offset: 0)

        #expect(request.path == "countries/v5")
        #expect(request.method == .get)
        #expect(request.headers.isEmpty)
        #expect(request.body == nil)
    }

    @Test func aPageOfTheListIsAskedForByItsOffsetWithTheProjection() {
        #expect(CountriesAPI.fetchCountries(offset: 200).queryParameters == [
            "limit": "100",
            "offset": "200",
            "response_fields": CountriesAPI.projection,
        ])
    }

    @Test func theProjectionListsTheFieldsTheAppReads() {
        #expect(CountriesAPI.projection ==
            "names.common,names.official,codes.alpha_2,codes.alpha_3,flag.emoji,region,subregion,population,capitals,currencies,languages,borders")
    }

    // MARK: - Search

    @Test func aSearchReadsTheCommonNameAlone() {
        let request = CountriesAPI.searchCountries(query: "can", offset: 0)

        #expect(request.path == "countries/v5/names.common")
        #expect(request.method == .get)
        #expect(request.headers.isEmpty)
        #expect(request.body == nil)
    }

    @Test func aSearchSendsTheTextWithThePagingOfTheList() {
        #expect(CountriesAPI.searchCountries(query: "can", offset: 100).queryParameters == [
            "q": "can",
            "limit": "100",
            "offset": "100",
            "response_fields": CountriesAPI.projection,
        ])
    }

    // MARK: - One country

    @Test func aCountryIsReadByItsThreeLetterCode() {
        let request = CountriesAPI.countryDetails(code: "DEU")

        #expect(request.path == "countries/v5/codes.alpha_3/DEU")
        #expect(request.method == .get)
        #expect(request.headers.isEmpty)
        #expect(request.body == nil)
    }

    @Test func aCountryIsAskedForWithTheProjectionAndNoPaging() {
        #expect(CountriesAPI.countryDetails(code: "DEU").queryParameters == [
            "response_fields": CountriesAPI.projection,
        ])
    }
}
