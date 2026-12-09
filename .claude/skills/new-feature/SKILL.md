---
name: new-feature
description: Use when adding to the worldExplorer app - a new screen, an action or a fact on a screen that exists, an endpoint, a value saved on the device, a new kind of failure the user is told about, or a second feature module - and when the user types /new-feature.
argument-hint: "<what to add, and the design it comes from>"
---

# New feature

One unit of work, from the request to a hand-over the developer can review and commit. The rules of `CLAUDE.md` apply throughout; this is the order of the work and the gates between its steps.

**The request:** $ARGUMENTS

Paths without a root are under `Modules/CountriesModule/`.

## 1. Settle what is being built

Do this before any file is written.

1. **Read** the request, the design it names, and the files of the nearest thing already built (the table in §4 names them). A screen without a design to build from is a question, not a guess; so is a new control on a screen that exists, when nothing says where it goes or what it looks like.
2. **Classify it.** The kind of addition says which steps of §2 apply:

| Addition | Steps |
|---|---|
| An action on a screen that exists (a button, a gesture) | 3, 5, 6, 7, 8 — and 2, 4 when it needs data the repository does not yet give |
| A fact shown on a screen that exists | 6, 7, 8 — and 1, 4 when `Country` does not carry it yet |
| A screen | all of them |
| An endpoint | 2, 3, 4, 5 |
| A value saved on the device | 2, 4, 5 |
| A failure the user must be told about differently | a `CountriesError.Reason`, its arm in `CountriesErrorMapper`, its icon and words in `UI/Presentation/CountriesError+Presentation.swift`, 8 |
| A feature with screens of its own | §5 first, then all of them |

   A step whose result already exists (the use case is there, the registration is there) is skipped; the hand-over says which were.

3. **Collect the questions that are the developer's to answer**, and ask them together, once, before building:
   - a rule of behaviour the request and the design do not state (when to refresh, what to show when a value is missing, what happens on failure);
   - anything that needs a change under `Packages/`. A `StyleGuide` component or icon is missing when what the design shows cannot be drawn from the ones that exist; putting existing components together inside the screen is not a change to the package and needs no question;
   - where a new control goes and what it looks like, when no design shows it;
   - taking away or replacing something that exists and that the request did not name (a mark, a control, a string, a state field);
   - where the data comes from, when more than one source could give it.

   Everything else gets the simplest reading (a distance, the order of two lines, how a row restacks at large text sizes); write each one down for the hand-over.

   If the developer cannot be reached, as in a session that runs unattended, build only what none of these questions touches. A change under `Packages/` is not made, and nothing that exists is taken away. The questions then open the hand-over, before *Built*.
4. **Say what the unit is** in a few lines: what will exist afterwards, the files to be added or changed, the suites that will cover it. If the request holds more than one unit (two screens; a screen and an unrelated change), name the first, build only that, and list the rest in the hand-over.

## 2. Build, from the domain outwards

Each step compiles against the one before. In every step the suite is written before the code it tests, also when it cannot be run in the session: it then says what the code must do, and the hand-over names it as never run.

| # | Step | Where | Its test |
|---|---|---|---|
| 1 | Domain model | `Sources/Domain/Model/` | a small suite in `Tests/Domain`, only when the value has a rule of its own |
| 2 | Repository protocol | `Sources/Domain/Repository/` | the stub in `Tests/Support` gains what the tests will script, hold and read |
| 3 | Use case: protocol and `Standard…` | `Sources/Domain/UseCase/<Group>/` | `Tests/Domain/<Verb><Noun>UseCaseTests.swift`: every decision it owns |
| 4 | Data: API case, DTO, entity, repository method | `Sources/Data/` | `CountriesAPITests`, `<Noun>DTOTests`, `Standard…RepositoryTests` |
| 5 | Registration | `Sources/DI/CountriesDependencyContainer.swift`, `Tests/Support/TestDependencies.swift` | `CountriesDependencyContainerTests`: resolves to the `Standard…` type |
| 6 | The screen's contract and view model | `Sources/UI/<Screen>/` | `<Screen>ViewModelTests`, `<Screen>ViewModelStateTests`, `<Screen>ViewState+Reading.swift` |
| 7 | The view and its previews | `Sources/UI/<Screen>/` | previews: one per situation of the design, plus dark at the largest text size; for a change to a screen that exists, its preview states brought up to date |
| 8 | Text | `Sources/UI/Resources/Localizable.xcstrings` | `CountriesCatalogTests`: the design's wording, entry by entry |
| 9 | Navigation | `Sources/UI/Coordinator/` | `NavigationTests`: the event ends on the coordinator's `path` |

What each step needs that its model file does not make obvious:

**1 — Model.** Check what `Country` already carries before adding a field; the list's projection already asks the server for all of them. A rule that belongs to the value goes into an extension of it.

**2 — Repository protocol.** `Sendable`, `async`, a doc comment that says what the method returns, what it saves and what it throws. A different store is a new protocol, not one more method on `CountryRepository`.

**3 — Use case.** A new action is a new use case, never a method added to one that exists. Which source, in which order, and what a failure becomes is decided here. One answer: `async throws`. An answer in steps: `AsyncThrowingStream` of a small `Equatable, Sendable` enum that throws only while there is nothing to show; after that a failure is one of its values.

**4 — Data.** Every request goes through the repository's one `fetchPage(_:)`, which maps errors. A DTO expects nothing: every field optional, `toDomain()` returns `nil` for a record that cannot be used. A persistent model never leaves the database closure, and a new one is added to the list in `CountriesDatabase.makeProvider`. A value for a file cache is encoded to `Data` first. Changing a model that exists changes the schema of a store already on a device: find out what SwiftData does with the change before relying on it.

**5 — Registration.** One line per new protocol, under its existential, the factory building with `init()` and nothing else:

```swift
container.register(as: (any AddToFavoritesUseCase).self, override: true) { StandardAddToFavoritesUseCase() }
```

`TestDependencies.register` gains the stub of a new repository protocol as a parameter with a default, and the real use case. A package a target imports for the first time is added to that target in `Package.swift`, and to the test target that needs it.

**6 — Contract and view model.** The `mvvm` skill (`.claude/skills/mvvm/`) has the pattern in full, with the ways it is usually misread; read it before a screen's first file. Five files: `…ViewState`, `…ViewEvent`, `…ViewModelEvent`, `…ViewModel`, `…ViewState+Preview`. A screen that never signals its owner uses `EmptyViewModelEvent`. Before moving on, the view model passes this list:

- [ ] Every stored property except `state` is `@ObservationIgnored`; `init` reads no injected property.
- [ ] `trigger(_:)` is synchronous, logs `event.logDescription` first, and each of its cases is one call.
- [ ] Each kind of change has one `update…` function that assigns the state fields it affects.
- [ ] The state holds no domain model and no computed property; fixed text is `let`, what changes is `var`.
- [ ] Work that may be given up is a stored `Task`; the newer request cancels the older; `guard !Task.isCancelled` follows each `await`.
- [ ] What a test must await is an internal `async` method or a `private(set)` task.
- [ ] Content on screen stays while a request for the same content runs.
- [ ] A caught unknown error is wrapped with `CountriesError(error)`; a cancellation changes nothing.
- [ ] Strings come from the catalog; numbers are formatted by the system (`population.formatted()`).
- [ ] Mappers are initialisers and static values on the presentation objects, in `private extension`s at the end of the file.

**7 — View.** Generic over `ViewModel`. One `List` (rows) or one `ScrollView` (cards) draws every state of the screen. Every closure is one `viewModel.trigger(…)`; every string comes from the state; every tappable thing is a component's button. The one exception is a toolbar item, which is the system's `Button` around a token's image (`favoriteButton` in `CountryDetailView`). Distances are named once in a `private enum Metrics`. Rows restack at `dynamicTypeSize.isAccessibilitySize`. Accessibility identifiers are kebab-case with the code last, and come from a static function on the view; in use are `country-row-<CODE>`, `border-<CODE>` and `detail-favorite-button`.

**8 — Text.** Keys in lowerCamelCase, the place first and the kind last (`bannerOfflineTitle`), in the alphabetical order Xcode writes them. A sentence is one entry, with placeholders for its variable parts; nothing is assembled from fragments. A key the unit leaves without a use is removed in the same unit (the copy scan reports it otherwise) and named in the hand-over.

```json
"favoriteAdd" : {
  "comment" : "Where the text appears, written for a translator.",
  "extractionState" : "manual",
  "localizations" : { "en" : { "stringUnit" : { "state" : "translated", "value" : "Add to favorites" } } }
}
```

**9 — Navigation.** A case of `CountriesRoute` with its `presentation`; its arm in `CountriesFlow.extract(from:)` and `makeViewModel(for:activeRoutes:)`, where the flow subscribes to the view model's events under `subscriptions[route]`; its view in `CountriesViewFactory`. `CountriesCoordinator` and `AppComposition` need no change for a screen inside the feature. A route is the key of its view model, so the same route twice on the stack shares one. A navigation test calls `connectFlows()` by hand; on screen `CoordinatorView` does it.

## 3. Close the unit

Run from the repository root, and fix what they report before handing over:

```bash
# The two scans under "Checks" in CLAUDE.md print nothing.
# The changed and the new Swift files parse.
{ git diff --name-only --diff-filter=d HEAD -- '*.swift'; git ls-files --others --exclude-standard -- '*.swift'; } | xargs xcrun swiftc -parse
# The catalog is valid JSON.
jq empty Modules/CountriesModule/Sources/UI/Resources/Localizable.xcstrings
# Every path listed is one this unit meant to touch.
git status --short
```

Then read the diff once against the ten rules of `CLAUDE.md`, and check that no file imports a module its target does not link.

The hand-over has these parts, in this order, and nothing is staged or committed:

```
Built            what exists now, in the words of the request
Checked          each check that was run, and what it printed
Not run          that nothing was compiled or run (or exactly what was), and the suites to run:
                 CountriesDomainTests/<Suite>, CountriesDataTests/<Suite>, CountriesUITests/<Suite>, …
Readings taken   each place the simplest reading was taken instead of asking
Open             questions still open; units of the request not built
To commit        git add <each path, one by one>
                 git commit -m "<plain imperative sentence>"
```

## 4. A worked example, and the models to copy

The star on the detail screen, as it is in the repository — an action on a screen that exists, which needed a new repository method:

| Step | File |
|---|---|
| 2 | `Sources/Domain/Repository/FavoritesRepository.swift` — `addFavorite(code:)`, `removeFavorite(code:)` |
| 3 | `Sources/Domain/UseCase/Favorites/AddToFavoritesUseCase.swift`, `StandardAddToFavoritesUseCase.swift` (and the `Remove…` pair) |
| 4 | `Sources/Data/Repository/StandardFavoritesRepository.swift` |
| 5 | `Sources/DI/CountriesDependencyContainer.swift`, `Tests/Support/TestDependencies.swift` |
| 6 | `Sources/UI/Detail/CountryDetailViewEvent.swift` — `.favoriteToggled`; `CountryDetailViewState.swift` — `FavoriteButton`; `CountryDetailViewModel.swift` — `toggleFavorite()`, `updateFavoriteButton()` |
| 8 | catalog keys `favoriteAdd`, `favoriteRemove` |
| tests | `Tests/Domain/AddToFavoritesUseCaseTests.swift`, `Tests/Data/StandardFavoritesRepositoryTests.swift`, `Tests/UI/CountryDetailViewModelTests.swift`, `Tests/DI/CountriesDependencyContainerTests.swift` |

| For | Copy the shape of |
|---|---|
| A screen of rows | `Sources/UI/List/` |
| A screen of cards | `Sources/UI/Detail/` |
| A use case that answers in steps | `Sources/Domain/UseCase/Countries/StandardFetchCountriesUseCase.swift` |
| A plain use case | `Sources/Domain/UseCase/Search/StandardSearchCountriesUseCase.swift` |
| A repository over network, database and cache | `Sources/Data/Repository/StandardCountryRepository.swift` |
| A repository over one cache | `Sources/Data/Repository/StandardFavoritesRepository.swift` |
| A view-model suite, and what a test reads off the state | `Tests/UI/CountryListViewModelTests.swift`, `Tests/UI/CountryListViewState+Reading.swift` |
| A repository suite over a scripted network | `Tests/Data/StandardCountryRepositoryTests.swift` |

## 5. A feature with screens of its own

Only when the addition has its own screens or tab; a capability of the countries screens stays in `CountriesModule`.

1. `Modules/<Feature>Module/` with the same four targets, a `…TestSupport` target and the four test targets; copy the shape of `Modules/CountriesModule/Package.swift`.
2. `<Feature>DependencyContainer.register(in:…)` in its DI target, and one call to it in `Modules/AppComposition/Sources/DI/DependencyContainer.swift`.
3. Its own `…Route`, `…Flow`, `…Coordinator` and `…ViewFactory`; a property for the coordinator on `AppCoordinator`. How the two features share the window (`RootView`) is the developer's decision: ask.
4. `Modules/AppComposition/Package.swift` gains the package and its `UI` and `DI` products. The Xcode project lists each module as a local package reference; the new one is added there the same way.
5. A String Catalog of its own in its UI target (`defaultLocalization: "en"`, `resources: [.process("Resources")]`).
6. If it needs countries, it depends on `CountriesDomain`, never on `CountriesData` or `CountriesUI`.
