---
name: mvvm
description: Use when writing, changing or reviewing a view model, a view state, a view event, a view-model event or a screen's SwiftUI view in worldExplorer, and when it is unclear where a piece of screen logic, a string or a piece of data belongs.
---

# MVVM, as this project does it

The names are the usual ones; the division of work is stricter than the usual one. Someone who knows MVVM from elsewhere will write a state that holds models, or a view model that rebuilds its state in `didSet`, and both are wrong here. Read the misreadings in §5 before writing a screen.

```
view  ──trigger(event)──►  view model  ──execute──►  use cases
view  ◄────── state ─────  view model  ◄── values, streams, failures
owner ◄── eventPublisher ─ view model
```

Paths are under `Modules/CountriesModule/`. The contract (`ViewModel`, `ViewState`, `ViewEvent`, `ViewModelEvent`, `PreviewViewModel`) comes from `Packages/MVVM`.

## 1. The five parts

| Part | Is | Never |
|---|---|---|
| `<Screen>ViewState` | the screen written down as values ready to draw: words, icons, rows, which chip is selected, which content is showing | holds a domain model, works anything out |
| `<Screen>ViewModel` | the keeper of the screen's domain data; turns each event into one named change and maps data into the state | holds a repository, decides where data comes from, navigates |
| `<Screen>ViewEvent` | what the person did, with the plain id or text the view has | says what should follow; carries a model |
| `<Screen>ViewModelEvent` | what is asked of whoever owns the screen (navigation, above all) | carries something the screen shows: that is state |
| `<Screen>View` | draws the state field by field and sends an event for everything a person does | resolves a string, decides what an action means, creates a `NavigationStack` |

## 2. The state holds presentation objects only

| Allowed | Not allowed |
|---|---|
| `String`, `Bool`, a number that is a layout fact | a domain model: `Country`, `CountrySnapshot`, `CountriesError` |
| `StyleGuide` tokens and value types: `Icon`, `StyleCardRowPosition` | a `Date` or a number still to be formatted, a `LocalizedStringResource`: the finished `String` is handed over |
| nested presentation `struct`s and `enum`s, arrays and optionals of them | a property worked out from other fields (`var isEmpty`, `var visibleRows`, a derived `content`) |
| an `id` as a plain `String` | a domain or view-model enum as an id |
| a default for a flag (`= false`) | a closure, a binding, a task |

The only computed members are the `id`s that `Identifiable` asks for.

Every state is made of the same five kinds of field:

| Kind | Declared | Example |
|---|---|---|
| Fixed text of the screen, VoiceOver labels included | `let String`, resolved from the catalog in the view model's initial state | `screenTitle`, `loadingAccessibilityLabel` |
| A set of choices | `var` array of an `Identifiable` object that carries its own `isSelected` | `filters: [FilterOption]` |
| Something that is there or not | `var` optional | `banner: Banner?` |
| The main area | `var content: Content`, an enum with one case per thing that can stand there | `.loading`, `.countries(…)`, `.message(Message)` |
| A sign of work under way | `var Bool = false` | `isRefreshing` |

A presentation object is shaped after the component that draws it: a `Message` has exactly what `StyleStateView` takes. One `message` case covers every reason there is nothing to show; the reasons differ in data, not in cases. An action is a value too: the view sends `.retry` when `actionTitle` is present.

## 3. The view model: data in, state out

`state` is the only observed property. The truth of the screen is a handful of private domain properties (`countries`, `favoriteCodes`, `selectedFilter`, `refreshFailure`, `isOffline`); the state is what they look like.

`trigger(_:)` is synchronous and reads as a table of contents: one log line, then one call per case. Between it and the state there are two kinds of function.

**A handler** takes something in (an event's payload, a use case's answer), changes the domain data, then calls the writers it affects:

```swift
private func updateFilterSelection(_ id: String) {
    guard let filter = availableFilters.first(where: { $0.rawValue == id }) else { return }
    selectedFilter = filter

    updateFilters()
    updateContent()
}
```

**A writer** reads the domain data and assigns one part of the state. Each part of the state has exactly one writer, it decides nothing about data, and it is safe to call more often than needed:

```swift
private func updateBanner() {
    if isOffline {
        state.banner = .offline
    } else if countries != nil, let failure = refreshFailure ?? searchFailure {
        state.banner = .init(failure: failure)
    } else {
        state.banner = nil
    }
}
```

A writer of something with several possible values is a ladder: the first condition that holds wins, and the order of the rungs is the priority. This stands in for a state machine. A new situation is a new rung at the right height, with a test for the rung above and the rung below.

**Mappers** are initialisers and static values on the presentation objects (`Row.init(country:isFavorite:)`, `Message.noFavorites`, `Banner.init(failure:)`), in `private extension`s at the end of the view model's file. They are pure, and they are where strings are resolved (`String(localized: .key)`) and values formatted (`population.formatted()`).

**Work that takes time** is started in a `Task`; one that may have to be given up is stored, the newer request cancels the older, and `guard !Task.isCancelled else { return }` follows every `await` before data is touched. What a test must await is an internal `async` method (`load()`) or a `private(set)` task; nothing else is opened for tests.

## 4. The view

Generic over `ViewModel` (`struct <Screen>View<VM: ViewModel>: View where VM.State == …, VM.Event == …`), so previews run on `PreviewViewModel` with states built by hand in `<Screen>ViewState+Preview.swift`. `body` is the main subview and the screen-level modifiers; every closure is one `viewModel.trigger(…)`.

The view keeps `@State` only for what is purely its own. The test: **would the view model do anything different if it knew?** If yes, it is a field of the state or a property of the view model. If no (a binding the system needs, a measured height, focus), it stays in the view with a doc comment.

## 5. Misreadings

| Tempting | Here |
|---|---|
| `State`, `Event` and `VMEvent` nested in the view model, as the short example in the `MVVM` package's README has them | top-level `<Screen>ViewState`, `<Screen>ViewEvent`, `<Screen>ViewModelEvent`, one file each |
| `@State private var viewModel: CountryListViewModel` in the view | `private let viewModel: VM`, generic; the coordinator owns the view model |
| `var title: LocalizedStringResource` in the state, `var filter: Filter` as the selected chip | a finished `String`; a `FilterOption` with a `String` id and its own `isSelected` |
| `var countries: [Country]` in the state, and the view picks the fields | the state has `Row`s of strings and flags; the view model maps |
| `var isEmpty: Bool { rows.isEmpty }` in the state | the view model assigns `content = .message(.noCountries)`; a derived fact the view model needs is a private computed property there |
| `var countries: [Country] = [] { didSet { updateState() } }`, or one `updateState()` that rebuilds everything | a handler changes the data and calls the writers it affects |
| `enum Phase { case idle, loading, loaded, failed }` in the view model | plain facts (`countries == nil`, `refreshFailure`) and a ladder in the writer |
| `if viewModel.state.rows.isEmpty { EmptyView… }` in the view | a `switch` over `state.content`; the view chooses a component and nothing else |
| `Text(.countriesTitle)`, `.navigationTitle("Countries")`, `Text("\(population)")` in the view | `state.screenTitle`; the mapper resolves and formats |
| `case openDetail(Country)`, `case reloadCountries` as view events | `case countrySelected(code: String)`, `case retry`: what happened, with a plain id |
| a view-model event `showError(String)` or `didLoad` | what the screen shows is state; a view-model event is a one-shot request to the owner (`openCountry(code:)`) |
| `init(repository:)`, or a repository in the view model at all | `@ObservationIgnored @Injected private var fetchCountries: any FetchCountriesUseCase` |
| "is the saved list still fresh?" decided in the view model | a use case decides sources and fallbacks; the view model shows what arrives |
| `.task { await viewModel.load() }` in the view, or an `async` `trigger` | `.onAppear { viewModel.trigger(.onAppear) }`; the view model starts the task |
| `func makeRows() -> [Row]` on the view model | `Row.init(country:isFavorite:)` in a `private extension` |
| a closure or a `Binding` in the state for a button | an id in the presentation object, and an event that carries it back |
| editing one row in place when a favourite changes | the rows are replaced as a whole by the content's writer |
| a spinner over the whole screen while refreshing | the content stays; a flag in the state shows a small indicator beside it |
| `NavigationLink`, `.sheet`, a `NavigationStack` in the screen | a view event, then a view-model event; the coordinator presents |

## 6. Checking one

- [ ] Every stored property of the view model except `state` is `@ObservationIgnored`; `init` reads no injected property.
- [ ] `trigger(_:)` is synchronous, logs `event.logDescription`, and each case is one call.
- [ ] Each part of the state has one writer; no `didSet`, no phase enum.
- [ ] The state has no domain type and no computed property except `id`.
- [ ] Every word the view shows or VoiceOver reads is a field of the state.
- [ ] The view's closures are single `trigger` calls; its `@State` passes the test of §4.
- [ ] Each situation of the design is a static preview state and a `#Preview`.
- [ ] Tests: `<Screen>ViewModelTests` (what is asked for and shown, event by event) and `<Screen>ViewModelStateTests` (how data becomes presentation objects), comparing whole objects with the helpers of `<Screen>ViewState+Reading.swift`.

## 7. The models

| For | File |
|---|---|
| A view model, part by part | `Sources/UI/List/CountryListViewModel.swift` |
| A state and its presentation objects | `Sources/UI/List/CountryListViewState.swift`, `Sources/UI/Detail/CountryDetailViewState.swift` |
| The two event types | `Sources/UI/List/CountryListViewEvent.swift`, `CountryListViewModelEvent.swift` |
| A view of rows, a view of cards | `Sources/UI/List/CountryListView.swift`, `Sources/UI/Detail/CountryDetailView.swift` |
| An action that changes saved data at once and saves in order | `toggleFavorite()` in `Sources/UI/Detail/CountryDetailViewModel.swift` |
| Preview states | `Sources/UI/List/CountryListViewState+Preview.swift` |
