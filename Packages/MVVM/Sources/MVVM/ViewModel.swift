import Combine
import Observation

/// Marker for a screen's immutable, renderable state.
///
/// A `ViewState` is the single value a view reads to draw itself. Model it as a
/// value type (usually a `struct`) so the view can diff it cheaply. Keeping it
/// `Equatable` is recommended but not required.
public protocol ViewState {}

/// Marker for an intent the view sends *into* the view model.
///
/// Model events as an `enum` — one case per user interaction (`tapSave`,
/// `didAppear`, `search(text:)`). The view model handles them in `trigger(_:)`.
public protocol ViewEvent {}

/// Marker for an event the view model emits *out* to its owner.
///
/// These are one-shot signals — navigation requests, "show alert", "dismiss" —
/// that the coordinator (or parent) reacts to through ``ViewModel/eventPublisher``.
/// State that the view renders belongs in ``ViewState``, not here.
public protocol ViewModelEvent {}

/// A ``ViewState`` for screens that render nothing configurable.
public struct EmptyViewState: ViewState, Equatable {
    public init() {}
}

/// A ``ViewModelEvent`` for view models that never signal their owner.
public enum EmptyViewModelEvent: ViewModelEvent {
    case noEvent
}

/// The contract every view model conforms to: a single observable ``state`` the
/// view renders, an intake for view intents (``trigger(_:)``), and an outlet for
/// signals back to the owner (``eventPublisher``).
///
/// Data flows one way. The view reads ``state`` and sends ``ViewEvent`` values
/// through ``trigger(_:)``; the view model mutates ``state`` in response and, for
/// things the view can't handle itself (navigation, alerts), sends a
/// ``ViewModelEvent`` through ``eventPublisher``.
///
/// Conformers apply the `@Observable` macro so SwiftUI re-renders when ``state``
/// changes — the protocol requires `Observable` but does not synthesize it:
///
/// ```swift
/// @MainActor
/// @Observable
/// final class CounterViewModel: ViewModel {
///     struct State: ViewState, Equatable { var count = 0 }
///     enum Event: ViewEvent { case increment }
///     enum VMEvent: ViewModelEvent { case reachedLimit }
///
///     private(set) var state = State()
///
///     private let eventSubject = PassthroughSubject<VMEvent, Never>()
///     var eventPublisher: AnyPublisher<VMEvent, Never> {
///         eventSubject.eraseToAnyPublisher()
///     }
///
///     func trigger(_ event: Event) {
///         switch event {
///         case .increment:
///             state.count += 1
///             if state.count >= 10 { eventSubject.send(.reachedLimit) }
///         }
///     }
/// }
/// ```
///
/// The whole contract is `@MainActor`: state is read and mutated on the main
/// actor, so views observe a consistent value and there is no data race to guard.
@MainActor
public protocol ViewModel: AnyObject, Observable {
    /// The state the view renders. Reassign it (or mutate its stored properties)
    /// to drive the view; Observation reports the change to any observing view.
    associatedtype State: ViewState
    /// The intents the view can send in through ``trigger(_:)``.
    associatedtype Event: ViewEvent
    /// The signals the view model can emit out through ``eventPublisher``.
    associatedtype VMEvent: ViewModelEvent

    /// The current, observable state of the screen.
    var state: State { get }

    /// Publishes each signal the view model emits to its owner. The owner
    /// (typically a coordinator) subscribes to react to navigation, alerts, etc.
    /// It never completes and never fails.
    var eventPublisher: AnyPublisher<VMEvent, Never> { get }

    /// Handles a view intent — the only way the view mutates state.
    func trigger(_ event: Event)
}
