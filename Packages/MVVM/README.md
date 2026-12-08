# MVVM

A tiny, opinionated contract for **unidirectional** view models on top of the
[Observation](https://developer.apple.com/documentation/observation) framework.
A view reads one observable **state**, sends **events** in, and the view model
signals its owner back out — nothing more. No base class, no
`ObservableObject`; just `@Observable`, three marker protocols and a Combine
publisher for the signals that go out.

```swift
import MVVM
```

## Concepts

Data flows in one direction:

```
      trigger(event)                 state (observed)
View ────────────────▶ ViewModel ────────────────▶ View
      ▲                    │
      │    eventPublisher  │
   Owner ◀─────────────────┘   (navigation, alerts, dismiss…)
```

- **`ViewState`** — the immutable value the view renders. A `struct`; keep it `Equatable`.
- **`ViewEvent`** — an intent the view sends *in* (`enum`: `.tapSave`, `.didAppear`, `.search(text:)`).
- **`ViewModelEvent`** — a one-shot signal the view model sends *out* to its owner (navigation, "show alert").
- **`ViewModel`** — the `@MainActor` protocol tying them together: one `state`, `trigger(_:)` in, `eventPublisher` out.

`state` is what the view draws; `eventPublisher` is for things the view can't do itself
(usually navigation, handled by the [Coordinator](../Coordinator/README.md)).

## 1. Write a view model

Apply the `@Observable` macro — the protocol requires `Observable` conformance
but doesn't synthesize it. Everything is `@MainActor`, so state is read and
mutated on the main actor with no data races to guard.

```swift
import Combine
import MVVM
import Observation

@MainActor
@Observable
final class SearchViewModel: ViewModel {
    struct State: ViewState, Equatable {
        var query = ""
        var results: [String] = []
        var isLoading = false
    }

    enum Event: ViewEvent {
        case didAppear
        case search(text: String)
        case selectResult(String)
    }

    enum VMEvent: ViewModelEvent {
        case openDetail(String)
    }

    private(set) var state = State()

    private let eventSubject = PassthroughSubject<VMEvent, Never>()
    var eventPublisher: AnyPublisher<VMEvent, Never> {
        eventSubject.eraseToAnyPublisher()
    }

    private let service: SearchService

    init(service: SearchService) {
        self.service = service
    }

    func trigger(_ event: Event) {
        switch event {
        case .didAppear:
            break
        case let .search(text):
            state.query = text
            Task { await runSearch(text) }          // async work, still on @MainActor
        case let .selectResult(result):
            eventSubject.send(.openDetail(result))   // signal the owner
        }
    }

    private func runSearch(_ text: String) async {
        state.isLoading = true
        state.results = await service.search(text)   // await hops off, resumes on main
        state.isLoading = false
    }
}
```

Mutating `state` (or any of its stored properties) is all it takes — Observation
tells SwiftUI to re-render. Only `trigger(_:)` mutates state; the view never
writes to it directly.

## 2. Render it

The view holds the view model with `@State` and reads `state`. There's no
`@ObservedObject` and no `$` bindings to the view model — plain Observation.

```swift
import SwiftUI

struct SearchView: View {
    @State private var viewModel: SearchViewModel

    init(viewModel: SearchViewModel) {
        _viewModel = State(wrappedValue: viewModel)
    }

    var body: some View {
        List(viewModel.state.results, id: \.self) { result in
            Button(result) { viewModel.trigger(.selectResult(result)) }
        }
        .searchable(text: Binding(
            get: { viewModel.state.query },
            set: { viewModel.trigger(.search(text: $0)) }
        ))
        .overlay { if viewModel.state.isLoading { ProgressView() } }
        .onAppear { viewModel.trigger(.didAppear) }
    }
}
```

## 3. Wire `eventPublisher` to the owner

The owner — typically a [Coordinator](../Coordinator/README.md) flow —
subscribes to `eventPublisher` to turn view model signals into navigation, and
keeps the subscription for as long as it wants the signals:

```swift
let viewModel = SearchViewModel(service: service)
viewModel.eventPublisher
    .sink { [weak self] event in
        switch event {
        case let .openDetail(id):
            self?.onNavigate?(.detail(id: id))
        }
    }
    .store(in: &cancellables)
```

The subject is private to the view model: only the view model sends, the owner
only listens. The publisher never completes and never fails.

## Previews & snapshot tests

`PreviewViewModel` is a ready-made conformer that renders a fixed state,
ignores every intent and never sends a signal — no need to build the real view model or its dependencies.
It's compiled into `DEBUG` builds only.

```swift
#Preview {
    SearchView(
        viewModel: PreviewViewModel(
            state: SearchViewModel.State(results: ["Alpha", "Beta"])
        )
    )
}
```

## Log-safe events

`ViewEvent.logDescription` (and the free `logSafeCaseName(of:)`) return an
event's **case name only** — never its associated values — so logging or
analytics can't leak whatever the user typed:

```swift
logger.log(.debug, "handling \(event.logDescription)")
// .search(text: "my password") → "search"
```

## Empty helpers

For screens that need no configurable state, or view models that never signal
their owner, use the provided placeholders instead of declaring empty types:

```swift
private(set) var state = EmptyViewState()
var eventPublisher: AnyPublisher<EmptyViewModelEvent, Never> {
    Empty(completeImmediately: false).eraseToAnyPublisher()
}
```

## Concurrency

The whole contract is `@MainActor` and the module builds in the **Swift 6
language mode with strict concurrency** enabled. Conformers are main-actor
isolated end to end: the view reads and the view model writes `state` on the
main actor, so observation is always consistent and there is no shared mutable
state to race on. Kick off async work from inside `trigger(_:)` with a `Task` —
`await` suspension points hop off the main actor and resume back on it before
touching `state`.

## Requirements

- iOS 17+ (Observation framework; Combine for the outgoing signals)
- Swift 6.0 toolchain
