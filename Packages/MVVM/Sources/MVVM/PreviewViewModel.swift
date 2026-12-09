#if DEBUG
    import Combine
    import Observation

    /// A ready-made ``ViewModel`` for SwiftUI previews and snapshot tests.
    ///
    /// It renders a fixed ``ViewState`` you hand it and ignores every intent, so a
    /// preview can show a screen in an exact state without building the real view
    /// model or its dependencies:
    ///
    /// ```swift
    /// #Preview {
    ///     CounterView(
    ///         viewModel: PreviewViewModel(state: .init(count: 9))
    ///     )
    /// }
    /// ```
    ///
    /// Available in `DEBUG` builds only — it never ships in a release binary.
    @MainActor
    @Observable
    public final class PreviewViewModel<
        State: ViewState,
        Event: ViewEvent,
        VMEvent: ViewModelEvent
    >: ViewModel {
        public private(set) var state: State

        /// Never emits: preview view models don't signal an owner.
        public var eventPublisher: AnyPublisher<VMEvent, Never> {
            Empty(completeImmediately: false).eraseToAnyPublisher()
        }

        /// Creates a preview view model pinned to `state`.
        public init(state: State) {
            self.state = state
        }

        /// No-op: preview view models don't react to intents.
        public func trigger(_: Event) {}
    }
#endif
