import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Testing

@Suite(.freshContainer)
struct ObserveConnectivityUseCaseTests {
    struct Scenario: Sendable, CustomTestStringConvertible {
        let reachability: [Bool]
        let reported: [Bool]

        var testDescription: String {
            "\(reachability) → \(reported)"
        }
    }

    static let scenarios = [
        Scenario(reachability: [true], reported: [true]),
        Scenario(reachability: [false], reported: [false]),
        Scenario(reachability: [false, true], reported: [false, true]),
        Scenario(reachability: [true, false, true], reported: [true, false, true]),
        Scenario(reachability: [false, false, true], reported: [false, true]),
        Scenario(reachability: [true, false, false, true, true], reported: [true, false, true]),
        Scenario(reachability: [], reported: []),
    ]

    @Test(arguments: ObserveConnectivityUseCaseTests.scenarios)
    func reportsTheFirstAnswerAndEachChange(scenario: Scenario) async {
        let monitor = StubConnectivityMonitor()
        DIContainer.shared.register(as: (any ConnectivityMonitoring).self) { monitor }
        TestDependencies.registerLogger()
        let sut = StandardObserveConnectivityUseCase()

        for isOnline in scenario.reachability {
            monitor.send(isOnline)
        }
        monitor.finish()

        var reported: [Bool] = []
        for await isOnline in sut.execute() {
            reported.append(isOnline)
        }
        #expect(reported == scenario.reported)
    }
}
