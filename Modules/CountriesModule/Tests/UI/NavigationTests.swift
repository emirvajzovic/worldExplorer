import CountriesTestSupport
import DI
import DITestSupport
import Testing
@testable import CountriesUI

@MainActor
@Suite(.freshContainer)
struct NavigationTests {
    @Test func theFeatureStartsAtTheCountryList() {
        let coordinator = CountriesCoordinator()

        #expect(coordinator.root == .countryList)
        #expect(coordinator.path.isEmpty)
        #expect(coordinator.sheet == nil)
        #expect(coordinator.fullScreenCover == nil)
    }

    @Test func theCountryListGetsItsViewModel() {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()

        #expect(coordinator.viewModel(for: .countryList, as: CountryListViewModel.self) != nil)
    }

    /// The list keeps its state while the feature is on screen.
    @Test func theCountryListKeepsOneViewModel() {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()

        let first = coordinator.viewModel(for: .countryList, as: CountryListViewModel.self)
        coordinator.syncStore()
        let second = coordinator.viewModel(for: .countryList, as: CountryListViewModel.self)

        #expect(first != nil)
        #expect(first === second)
    }

    @Test func theCountryListIsPushed() {
        #expect(CountriesRoute.countryList.presentation == .push)
    }
}
