#if DEBUG
    import Combine
    import Testing
    @testable import MVVM

    private struct DemoState: ViewState, Equatable {
        var title: String
    }

    private enum DemoEvent: ViewEvent {
        case tap
    }

    private enum DemoVMEvent: ViewModelEvent {
        case done
    }

    @MainActor
    struct PreviewViewModelTests {

        private func makeSUT(
            title: String = "hello"
        ) -> PreviewViewModel<DemoState, DemoEvent, DemoVMEvent> {
            PreviewViewModel(state: DemoState(title: title))
        }

        @Test("It renders exactly the state it was created with.")
        func whenCreated_shouldExposeGivenState() {
            let sut = makeSUT(title: "pinned")

            #expect(sut.state == DemoState(title: "pinned"))
        }

        @Test("Triggering intents is a no-op and never changes state.")
        func whenTriggered_shouldStayUnchanged() {
            let sut = makeSUT(title: "stable")

            sut.trigger(.tap)

            #expect(sut.state == DemoState(title: "stable"))
        }

        @Test("Triggering never sends through eventPublisher.")
        func whenTriggered_shouldNotEmitEvents() {
            let sut = makeSUT()
            var emitted = false
            var cancellables: Set<AnyCancellable> = []
            sut.eventPublisher
                .sink { _ in emitted = true }
                .store(in: &cancellables)

            sut.trigger(.tap)

            #expect(emitted == false)
        }
    }
#endif
