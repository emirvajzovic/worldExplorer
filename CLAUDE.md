# worldExplorer

An iOS app that browses the world's countries from the REST Countries API: a list with live search and a Favorites filter, a detail screen with bordering countries, and saved data when the device is offline. SwiftUI, Swift 6 language mode, iOS 17. Apple frameworks and this repository's local packages only; there is no third-party dependency.

## Layout

```
worldExplorer/             the app target: WorldExplorerApp.swift and the asset catalog
Modules/AppComposition/    the app's wiring: AppConfiguration, registration, AppCoordinator, RootView
Modules/CountriesModule/   the feature, one target per layer

   CountriesUI ──► CountriesDomain ◄── CountriesData
                        ▲                   ▲
                        └─── CountriesDI ───┘

Packages/                  Cache · Coordinator · Database · DI · Logger · MVVM · Networking · RemoteImage · StyleGuide
Config/                    Project.xcconfig, App.xcconfig, Info.plist
```

- UI and Data depend on Domain and never on each other. Only `CountriesDI` sees both. The app imports `AppComposition` alone. The package manifests enforce this: when an import does not resolve, the code is in the wrong target. Do not add the dependency.
- Nothing is added to the app target: no feature code, and no code that needs a test (it would need the app as a test host).
- `Packages/` is used as it is. Build on a package's existing API even when the feature code comes out less neat; ask before changing anything there.
- A package is added to a target's dependencies by the change that first imports it.

## Rules
These are binding, not preferences.

1. **Every action goes through a use case.** A view model never holds a repository. One action per use case, a verb for a name (`FetchCountriesUseCase`, `AddToFavoritesUseCase`), one method `execute`, a protocol and its `Standard…` implementation side by side. Which source is asked, in which order, and what a failure becomes is decided there, so a view model only maps what arrives to the screen.
2. **A repository injects providers directly** (`any NetworkProvider`, `any DatabaseProvider`, `any Cache`). No `…Service` or `…Store` protocol under it: the provider protocol is already the seam. An endpoint is a case of `CountriesAPI`, the one enum that conforms to `NetworkRequest`.
3. **Dependencies arrive through `@Injected`**, at every level. An initialiser takes values, never a dependency, and never reads an injected property.
4. **A view state holds presentation objects only**: strings, flags, `StyleGuide` tokens, small nested structs and enums. No domain model and no computed property. The view model keeps the domain data and changes the state through one `update…` function per kind of change, called from `trigger(_:)`. No `didSet` that rebuilds the state, no phase or state-machine enum. A mapper is an initialiser on the presentation object, in a `private extension` at the end of the view model's file. The `mvvm` skill has the pattern in full.
5. **Feature views are assembled from `StyleGuide`.** No `Color`, `Font`, spacing or radius number, `systemName:`, `onTapGesture` or `lineLimit` in feature code. Icons are tokens too: no component takes a raw symbol name. A component or icon that is missing is a question first; public components carry the `Style` prefix.
6. **Every string a person reads or hears is a catalog entry** in `Modules/CountriesModule/Sources/UI/Resources/Localizable.xcstrings`: a hand-named key, `"extractionState" : "manual"`, a comment for a translator. It is resolved in the view model or a mapper with `String(localized: .key)` and reaches the view through the state. A view never resolves a string.
7. **Content on screen stays there while a request for it runs.** A small indicator beside it; the full-size one only when there is nothing to show.
8. **Behaviour comes from the assignment.** Where it is silent, take the simplest behaviour. Do not add a threshold, an expiry, a retry policy or a fallback of your own; if one seems necessary, ask and say that the assignment does not contain it.
9. **Below a view model everything throws `CountriesError` or `CancellationError`.** Network errors are translated once, in `CountriesErrorMapper`, where the repository meets the network. A cancellation is never an error value and is never shown.
10. **Logs are debug lines through the injected `any Logger`**: counts, sources, a failure's reason. Never the text of a search, a key, or an event's payload.

## Behaviour that is decided

These look like things to improve. They are deliberate.

- A complete list from the server is valid for 10 minutes; while it is valid, a fetch does not ask the network. Pull to refresh, Try Again and Reload always ask.
- A search filters the list on hand at once. The server is asked for every non-blank text after a pause (by common name) and its answer can add rows, never remove one: a country it finds is shown even when the list on hand does not hold it.
- Being offline is learned from a failed request. The connectivity monitor only drives the banner and the reload when the connection returns.
- The detail takes the country from the valid cached list without asking the server; otherwise it shows the saved country, then the server's record.
- "No match" is not an error: the API answers 200 with an empty list, for a search and for a lookup by code.
- Without an API key the app runs on the API's public demo key, which answers every request with one sample country.

## The shape of each type

| Kind | Declared as |
|---|---|
| View model | `@MainActor @Observable final class <Screen>ViewModel: ViewModel`; every stored property except `state` is `@ObservationIgnored` |
| Use case | `public final class Standard<Verb><Noun>UseCase: <Verb><Noun>UseCase, @unchecked Sendable`, `public init() {}` |
| Repository | `public actor Standard<Noun>Repository: <Noun>Repository`, `public init() {}` |
| View | `struct <Screen>View<VM: ViewModel>: View where VM.State == …, VM.Event == …`, so previews run on `PreviewViewModel` |
| View state, events | `struct <Screen>ViewState: ViewState, Equatable`; `enum <Screen>ViewEvent: ViewEvent, Equatable` carrying plain values; `enum <Screen>ViewModelEvent: ViewModelEvent, Equatable` |
| DTO | internal `struct <Noun>DTO: Decodable, Sendable`, every field optional; `toDomain()` normalises and returns `nil` for a record that cannot be used |

`trigger(_:)` is synchronous and each of its cases is one call. Async work that may have to be given up lives in a stored `Task`; the newer request cancels the older, and after every `await` comes `guard !Task.isCancelled` before data is touched.

## Adding a screen or a capability

The `/new-feature` skill (`.claude/skills/new-feature/`) carries this out step by step, with the gates and the hand-over; what follows is the map.

Work from the domain outwards; each step compiles against the one before. The test is written before the code.

1. **Domain model** in `Sources/Domain/Model/`: a `public` value type, `Equatable` or `Hashable`, `Sendable`, an explicit `public init`.
2. **Repository protocol** in `Sources/Domain/Repository/`: the method, with a doc comment that says what it returns, saves and throws.
3. **Use case** in `Sources/Domain/UseCase/<Group>/`. One answer is `async throws`; an answer that arrives in steps is an `AsyncThrowingStream` of a small enum (`StandardFetchCountriesUseCase` is the model).
4. **Data**: the case of `CountriesAPI`, the DTO, the entity if something is saved, and the method on the `Standard…Repository` actor. Every network call goes through the repository's one `fetchPage(_:)`.
5. **Registration**: one line in `Sources/DI/CountriesDependencyContainer.swift`, under the existential, with `override: true`; the same in `Tests/Support/TestDependencies.swift`.
6. **The screen** in `Sources/UI/<Screen>/`: `…View`, `…ViewModel`, `…ViewState`, `…ViewEvent`, `…ViewModelEvent`, and `…ViewState+Preview` with one static state and one `#Preview` per situation of the design.
7. **Navigation** in `Sources/UI/Coordinator/`: a case of `CountriesRoute`, its arm in `CountriesFlow` (one subscription per route), its view in `CountriesViewFactory`. A screen never creates a `NavigationStack` or another screen; its view model asks with a `ViewModelEvent`.
8. **Text**: the catalog entries, worded as the design words them.
9. **Tests**, per layer (below), then the checks.

Paths without a root are under `Modules/CountriesModule/`.

## Tests

Swift Testing, one suite per file, in the test target of the layer (`Tests/Domain`, `Data`, `UI`, `DI`); shared fixtures and stubs are in `Tests/Support`.

- `@Suite(.freshContainer)` on every suite that registers anything. **Register first, then create the subject**: `@Injected` captures the container that is current when its owner is created.
- A test's name is a sentence about behaviour in the domain's words (`aRefreshThatFailsKeepsTheListAndSaysWhy`), not the name of a method.
- View-model tests run the real use cases over stub repositories (`TestDependencies.register(…)`). There are no stub use cases: to test a failure, script the repository.
- Repository tests run the real repository over `ScriptedNetworkProvider`, a database in memory and a real cache. Never the real store.
- Waiting, in order of preference: await an internal async method (`await sut.load()`); await a stored task (`await sut.searchTask?.value`); `#expect(await eventually { … })` for work a `trigger` starts on its own; a `Gate` to look at the moment during a request.
- A screen needs `<Screen>ViewModelTests` (what is asked for and shown, event by event), `<Screen>ViewModelStateTests` with `<Screen>ViewState+Reading.swift` (how data becomes presentation objects), its wording in `CountriesCatalogTests`, and its route in `NavigationTests`. Views are not unit-tested; their check is the previews.

## Traps

| Trap | What to do |
|---|---|
| A container factory, or an `init`, that resolves from the container | deadlock. Factories only build; read an injected property in a method |
| Registering `StandardFoo.self` and injecting `any Foo` | not found: the key is the spelled type. Register under `(any Foo).self` |
| `@Injected` in an `@Observable` class without `@ObservationIgnored` | does not compile |
| `import OSLog` next to `import Logger`, or `Logger` without `any` | the names collide with `os.Logger` |
| A `Codable` value put straight into a file cache; a TTL policy over file storage | not stored; never expires after a relaunch. Encode to `Data`; keep TTL to memory |
| A screen state with a scroll view of its own | the large title jumps. One `List` or `ScrollView` draws every state of a screen |
| The same route twice on the stack (Germany → France → Germany) | one view model serves both. Keep nothing that belongs to a single visit in it |
| An empty search text sent to the server | 400. A blank text is never sent |

## Checks

Hooks in `.claude/settings.json` hold Claude to these rules as it works. `.claude/hooks/rules.py` refuses an edit that adds a finding, asks the developer before a change under `Packages/`, a new feature component or a control StyleGuide lacks, and at the end of a turn checks every file the turn changed. `.claude/hooks/hook.py` refuses git writes and reading `.env`, and asks before a build. A refusal names its rule. Fix the code; if the rule is wrong, ask. `python3 .claude/hooks/rules.py` runs the same rules over the repository.

Run from the repository root. Both pass when they print nothing.

```bash
# Feature UI that bypasses the style guide, truncates text, or taps without a button.
grep -rnE '\.font\(|\bFont\.|systemName:|systemImage:|\bColor[.(]|(foregroundStyle|tint)\(\.|cornerRadius: *[0-9]|spacing: *[1-9]|(padding|frame)\(([^)]*[ (:,])?[0-9]|\.lineLimit\(|minimumScaleFactor|truncationMode|onTapGesture' Modules/CountriesModule/Sources/UI

# String literals handed to the UI, incomplete catalog entries, unused keys.
CATALOG=Modules/CountriesModule/Sources/UI/Resources/Localizable.xcstrings
grep -rnE '\b(Text|Label|Button|Toggle|Section|Picker|Menu|Link|NavigationLink|LabeledContent|ProgressView|TextField|ContentUnavailableView|Image)\( *"|\.(navigationTitle|accessibilityLabel|accessibilityValue|accessibilityHint|alert|confirmationDialog|help|badge)\( *"|\b(title|subtitle|message|prompt|label|value|text|accessibilityLabel|action): *(\.init\( *)?"|\? *"[^"]|String\(localized: *"|LocalizedStringKey|NSLocalizedString' worldExplorer/App Modules/AppComposition/Sources Modules/CountriesModule/Sources/UI
jq -r '.strings | to_entries[] | select(.value.extractionState != "manual" or ((.value.comment // "") == "") or (.value.localizations.en == null)) | "incomplete: " + .key' "$CATALOG"
for key in $(jq -r '.strings | keys[]' "$CATALOG"); do grep -rqE "\.$key\b" worldExplorer Modules --include='*.swift' || echo "unused: $key"; done
```

If a line that is not user-facing text trips a scan, name the constant instead of weakening the pattern.

Build and tests (any installed iOS 17+ simulator; a `warning:` line counts as a failure):

```bash
SIM='platform=iOS Simulator,name=iPhone 16'
xcodebuild build -project worldExplorer.xcodeproj -scheme worldExplorer -destination "$SIM"
(cd Modules/CountriesModule && xcodebuild test -scheme CountriesModule-Package -destination "$SIM")   # one suite: -only-testing:CountriesDataTests/CountryDTOTests
(cd Modules/AppComposition && xcodebuild test -scheme AppComposition -destination "$SIM")
(cd Packages/StyleGuide && xcodebuild test -scheme StyleGuide -destination "$SIM")
```

## How work is done here

- **One unit, then stop.** A unit is one screen from its design with the data it needs, or one change that was asked for. Hand over and wait.
- **You never stage, commit, push or touch a branch.** The developer reviews and commits each unit. The hand-over suggests the paths to stage, named one by one (never `git add -A`), and a plain imperative message such as `Add country detail screen`, with no ticket prefix.
- **A build or a test run takes minutes and is the developer's call.** Unless asked for one, run the checks above and whatever can be verified statically, then say in the hand-over exactly what was checked and how, that nothing was compiled or run, and which suites to run.
- **Ask before building, not after**, when the answer is a rule of behaviour, a change under `Packages/` (a missing `StyleGuide` component or icon included), where a control goes that no design shows, or taking away something that exists and that the request did not name. Otherwise take the simplest reading and say so in the hand-over.
- **The API key lives in the git-ignored `.env`** (`.env.example` is the template). Never print it, and never copy a key into a source file, a test, a document or a commit message.

## Code style, briefly

- A file imports every module whose members it uses, in alphabetical order. The compiler enforces this in the app target only (member import visibility is on there); in the packages it is a habit to keep.
- One type per file, named after it; an addition to a type is `Type+Topic.swift`. Classes are `final`; existentials are spelled `any`; a `switch` over an enum is exhaustive, without `default`.
- `public` only on what another target uses, with an explicit `public init`. Members are `private` unless a test needs them.
- Doc comments are whole sentences in plain words that say what a thing is or does for its caller, and why. A comment inside a function gives the reason a line exists; it never repeats the line. No `TODO`, no file header.
- American spelling in identifiers, comments, catalog text and logs (`favorite`, `color`).
- Where two files differ in a small habit, follow the file you are in.

## Models to copy

| For | Look at |
|---|---|
| A view model, a view | `Sources/UI/List/CountryListViewModel.swift`, `CountryListView.swift` |
| A screen of cards instead of rows | `Sources/UI/Detail/` |
| A use case that answers in steps | `Sources/Domain/UseCase/Countries/StandardFetchCountriesUseCase.swift` |
| A plain use case | `Sources/Domain/UseCase/Search/StandardSearchCountriesUseCase.swift` |
| A repository | `Sources/Data/Repository/StandardCountryRepository.swift` |
| A small repository over a cache | `Sources/Data/Repository/StandardFavoritesRepository.swift` |
| A view-model suite, a repository suite | `Tests/UI/CountryListViewModelTests.swift`, `Tests/Data/StandardCountryRepositoryTests.swift` |
| Tokens and components | `Packages/StyleGuide/Sources/StyleGuide/` |
