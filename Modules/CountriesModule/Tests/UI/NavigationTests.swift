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

    // MARK: - Detail

    @Test func theDetailIsPushed() {
        #expect(CountriesRoute.countryDetail(code: "DEU").presentation == .push)
    }

    @Test func aDetailRouteGetsADetailViewModel() {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()

        #expect(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self) != nil)
    }

    /// Everything from the event to the stack happens before `trigger` returns.
    @Test func selectingACountryPushesItsDetail() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        let list = try #require(coordinator.viewModel(for: .countryList, as: CountryListViewModel.self))

        list.trigger(.countrySelected(code: "DEU"))

        #expect(coordinator.path == [.countryDetail(code: "DEU")])
    }

    @Test func selectingABorderPushesItsDetail() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        let germany = try #require(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self))

        germany.trigger(.borderSelected(code: "FRA"))

        #expect(coordinator.path == [.countryDetail(code: "DEU"), .countryDetail(code: "FRA")])
    }

    /// Germany → France → Germany: the same route twice is one view model,
    /// and it is still there after the top one is popped.
    @Test func aBorderLoopKeepsPushing() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        let germany = try #require(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self))
        germany.trigger(.borderSelected(code: "FRA"))
        let france = try #require(coordinator.viewModel(for: .countryDetail(code: "FRA"), as: CountryDetailViewModel.self))

        france.trigger(.borderSelected(code: "DEU"))

        #expect(coordinator.path == [.countryDetail(code: "DEU"), .countryDetail(code: "FRA"), .countryDetail(code: "DEU")])
        #expect(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self) === germany)

        coordinator.pop()
        coordinator.syncStore()

        #expect(coordinator.path == [.countryDetail(code: "DEU"), .countryDetail(code: "FRA")])
        #expect(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self) === germany)
    }

    @Test func poppingToTheListLetsTheDetailViewModelsGo() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        weak let germany = coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self)
        #expect(germany != nil)

        coordinator.popToRoot()
        coordinator.syncStore()

        #expect(germany == nil)
    }

    /// The flow listens to a view model only while there is one. What it kept
    /// for a detail that left the stack goes when the next screen is built.
    @Test func theFlowStopsListeningToADetailThatLeftTheStack() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        let flow = try #require(coordinator.flows.first as? CountriesFlow)
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        #expect(Set(flow.subscriptions.keys) == [.detail(code: "DEU")])
        coordinator.popToRoot()
        coordinator.syncStore()

        coordinator.navigate(to: .countryDetail(code: "FRA"))

        #expect(Set(flow.subscriptions.keys) == [.detail(code: "FRA")])
    }

    /// A detail built again after it left the stack still leads somewhere.
    @Test func aDetailThatComesBackStillPushesItsBorders() throws {
        TestDependencies.register()
        let coordinator = CountriesCoordinator()
        coordinator.connectFlows()
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        coordinator.popToRoot()
        coordinator.syncStore()
        coordinator.navigate(to: .countryDetail(code: "DEU"))
        let germany = try #require(coordinator.viewModel(for: .countryDetail(code: "DEU"), as: CountryDetailViewModel.self))

        germany.trigger(.borderSelected(code: "FRA"))

        #expect(coordinator.path == [.countryDetail(code: "DEU"), .countryDetail(code: "FRA")])
    }
}
