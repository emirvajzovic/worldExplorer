import CountriesDomain
import Testing

struct CountriesConfigurationTests {
    @Test func keepsTheDemoModeFlag() {
        #expect(CountriesConfiguration(isDemoMode: true).isDemoMode)
        #expect(!CountriesConfiguration(isDemoMode: false).isDemoMode)
    }

    @Test func defaultsToTheProductionDebounce() {
        #expect(CountriesConfiguration(isDemoMode: false).searchDebounce == .milliseconds(400))
    }

    @Test func keepsAGivenDebounce() {
        #expect(CountriesConfiguration(isDemoMode: false, searchDebounce: .zero).searchDebounce == .zero)
    }
}
