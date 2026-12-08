import Foundation
import Testing
@testable import CountriesData

struct CountriesAPITests {
    @Test func baseURLIsTheVersionedCountriesEndpoint() {
        #expect(CountriesAPI.baseURL.absoluteString == "https://api.restcountries.com/countries/v5")
    }
}
