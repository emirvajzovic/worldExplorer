import Testing
@testable import AppComposition

struct AppConfigurationTests {
    @Test func theBaseURLIsTheHostOfTheAPI() {
        #expect(AppConfiguration.apiBaseURL?.absoluteString == "https://api.restcountries.com")
    }

    @Test func aConfiguredKeyIsUsed() {
        let configuration = AppConfiguration(configuredAPIKey: "rc_live_abc")

        #expect(configuration.apiKey == "rc_live_abc")
        #expect(!configuration.isDemoMode)
    }

    @Test func whiteSpaceAroundTheKeyIsDropped() {
        #expect(AppConfiguration(configuredAPIKey: "  rc_live_abc\n").apiKey == "rc_live_abc")
    }

    /// The last one is what the Info.plist holds when the build setting does not exist.
    @Test(arguments: [nil, "", "   ", "$(REST_COUNTRIES_API_KEY)"])
    func withoutAKeyTheAppRunsOnTheDemoKey(configured: String?) {
        let configuration = AppConfiguration(configuredAPIKey: configured)

        #expect(configuration.apiKey == AppConfiguration.demoAPIKey)
        #expect(configuration.isDemoMode)
    }

    @Test func theDemoKeyItselfMeansDemoMode() {
        #expect(AppConfiguration(configuredAPIKey: AppConfiguration.demoAPIKey).isDemoMode)
    }

    @Test func readsTheKeyFromTheInfoDictionary() {
        let configuration = AppConfiguration(infoDictionary: [AppConfiguration.apiKeyInfoKey: "rc_live_abc"])
        #expect(configuration.apiKey == "rc_live_abc")
    }

    @Test(arguments: [[String: String](), [AppConfiguration.apiKeyInfoKey: ""]])
    func anInfoDictionaryWithoutAKeyMeansDemoMode(info: [String: String]) {
        #expect(AppConfiguration(infoDictionary: info).isDemoMode)
        #expect(AppConfiguration(infoDictionary: nil).isDemoMode)
    }
}
