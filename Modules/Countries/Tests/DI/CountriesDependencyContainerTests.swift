import CountriesDI
import CountriesDomain
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct CountriesDependencyContainerTests {
    @Test(arguments: [true, false])
    func registersTheConfiguration(isDemoMode: Bool) {
        CountriesDependencyContainer.register(in: .shared, isDemoMode: isDemoMode)

        let configuration = DIContainer.shared.resolve(CountriesConfiguration.self)
        #expect(configuration == CountriesConfiguration(isDemoMode: isDemoMode))
    }

    @Test func registeringAgainReplacesTheConfiguration() {
        CountriesDependencyContainer.register(in: .shared, isDemoMode: false)
        CountriesDependencyContainer.register(in: .shared, isDemoMode: true)

        #expect(DIContainer.shared.resolve(CountriesConfiguration.self).isDemoMode)
    }
}
