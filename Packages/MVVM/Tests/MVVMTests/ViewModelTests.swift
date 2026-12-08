import Combine
import Observation
import Testing
@testable import MVVM

// MARK: - Test doubles

/// A minimal, realistic conformer used across the suite: it owns observable
/// state, mutates it in response to intents, and signals its owner at a limit.
@MainActor
@Observable
private final class CounterViewModel: ViewModel {
    struct State: ViewState, Equatable {
        var count = 0
    }

    enum Event: ViewEvent {
        case increment
        case set(value: Int)
    }

    enum VMEvent: ViewModelEvent {
        case reachedLimit
    }

    private(set) var state = State()

    private let eventSubject = PassthroughSubject<VMEvent, Never>()
    var eventPublisher: AnyPublisher<VMEvent, Never> {
        eventSubject.eraseToAnyPublisher()
    }

    let limit: Int

    init(limit: Int = 10) {
        self.limit = limit
    }

    func trigger(_ event: Event) {
        switch event {
        case .increment:
            state.count += 1
        case let .set(value):
            state.count = value
        }
        if state.count >= limit {
            eventSubject.send(.reachedLimit)
        }
    }
}

// MARK: - Contract

@MainActor
struct ViewModelTests {

    @Test("trigger mutates the state the view renders.")
    func whenTriggered_shouldUpdateState() {
        let sut = CounterViewModel()

        sut.trigger(.increment)
        sut.trigger(.increment)

        #expect(sut.state.count == 2)
    }

    @Test("trigger carries associated values into the new state.")
    func whenTriggeredWithPayload_shouldApplyIt() {
        let sut = CounterViewModel()

        sut.trigger(.set(value: 7))

        #expect(sut.state.count == 7)
    }

    @Test("The view model signals its owner through eventPublisher.")
    func whenLimitReached_shouldEmitEvent() {
        let sut = CounterViewModel(limit: 3)
        var received: [CounterViewModel.VMEvent] = []
        var cancellables: Set<AnyCancellable> = []
        sut.eventPublisher
            .sink { received.append($0) }
            .store(in: &cancellables)

        sut.trigger(.set(value: 3))

        #expect(received == [.reachedLimit])
    }

    @Test("No owner event fires while the state stays below the limit.")
    func whenBelowLimit_shouldNotEmitEvent() {
        let sut = CounterViewModel(limit: 3)
        var eventCount = 0
        var cancellables: Set<AnyCancellable> = []
        sut.eventPublisher
            .sink { _ in eventCount += 1 }
            .store(in: &cancellables)

        sut.trigger(.increment)

        #expect(eventCount == 0)
    }

    @Test("Mutating state through trigger notifies Observation observers.")
    func whenStateChanges_shouldNotifyObservers() {
        // onChange is @Sendable under strict concurrency; the tracked change
        // fires synchronously on this actor, so a reference box is race-free here.
        final class Flag: @unchecked Sendable { var didChange = false }

        let sut = CounterViewModel()
        let flag = Flag()

        withObservationTracking {
            _ = sut.state
        } onChange: {
            flag.didChange = true
        }

        sut.trigger(.increment)

        #expect(flag.didChange)
    }
}

// MARK: - Empty types

struct EmptyTypeTests {

    @Test("EmptyViewState instances are equal.")
    func emptyViewState_shouldBeEqual() {
        #expect(EmptyViewState() == EmptyViewState())
    }

    @Test("EmptyViewModelEvent has a single noEvent case.")
    func emptyViewModelEvent_shouldExposeNoEvent() {
        #expect(EmptyViewModelEvent.noEvent == .noEvent)
    }
}
