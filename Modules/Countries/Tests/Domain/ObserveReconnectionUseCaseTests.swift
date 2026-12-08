import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct ObserveReconnectionUseCaseTests {
    struct Scenario: Sendable, CustomTestStringConvertible {
        let reachability: [Bool]
        let returns: Int

        var testDescription: String {
            "\(reachability) → \(returns)"
        }
    }

    static let scenarios = [
        Scenario(reachability: [false, true], returns: 1),
        Scenario(reachability: [true], returns: 0),
        Scenario(reachability: [true, false], returns: 0),
        Scenario(reachability: [false, true, false, true], returns: 2),
        Scenario(reachability: [false, true, true], returns: 1),
        Scenario(reachability: [false, false, true], returns: 1),
        Scenario(reachability: [], returns: 0),
    ]

    @Test(arguments: ObserveReconnectionUseCaseTests.scenarios)
    func reportsEachChangeFromOfflineToOnline(scenario: Scenario) async {
        let monitor = StubConnectivityMonitor()
        DIContainer.shared.register(as: (any ConnectivityMonitoring).self) { monitor }
        let sut = StandardObserveReconnectionUseCase()

        for isOnline in scenario.reachability {
            monitor.send(isOnline)
        }
        monitor.finish()

        var returns = 0
        for await _ in sut.execute() {
            returns += 1
        }
        #expect(returns == scenario.returns)
    }
}
