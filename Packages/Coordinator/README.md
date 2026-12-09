# Coordinator

A navigation coordinator that keeps **navigation state**, **screen ownership**, and **view model lifecycle** out of your views. The core is pure state — no UIKit or SwiftUI types — and two thin renderers translate that state to `NavigationStack` (SwiftUI) or `UINavigationController` (UIKit). Because the state is the source of truth, the same coordinator and flows work under either framework, and deep linking is just an assignment.

## Concepts

- **`Route`** — a `Hashable` value (typically an enum) naming every screen, plus how it prefers to be presented (`push`, `sheet`, `fullScreenCover`).
- **`Coordinatable`** — the coordinator: owns `path`, `sheet`, `fullScreenCover`, and decides how to respond when a flow asks to navigate. Must be `@Observable`.
- **`Flow`** — a feature module that owns a subset of routes. It builds view models for its own screens and emits navigation requests through `onNavigate`; it never touches the stack itself.
- **`RouteStore`** — route-keyed storage for view models. Entries live exactly as long as their route is on screen; the framework evicts everything else on every navigation change (including system back and interactive sheet dismissal). Nobody cleans up by hand.
- **Renderers** — `CoordinatorView` (SwiftUI) and `CoordinatorViewController` (UIKit) observe the coordinator and keep the real navigation stack in sync, both ways.

## 1. Define routes

```swift
import Coordinator

enum AppRoute: Route {
    case home
    case detail(id: Int)
    case settings

    var presentation: PresentationStyle {
        switch self {
        case .settings: .sheet
        default: .push
        }
    }
}
```

## 2. Write a flow

A flow declares which routes it owns (`extract`) and builds view models for them. Navigation intent goes out through `onNavigate` — the coordinator decides what actually happens.

```swift
@MainActor
final class HomeFlow: Flow {
    enum HomeRoute: Hashable {
        case home
        case detail(id: Int)
    }

    var onNavigate: ((AppRoute) -> Void)?

    func extract(from route: AppRoute) -> HomeRoute? {
        switch route {
        case .home: .home
        case let .detail(id): .detail(id: id)
        default: nil
        }
    }

    func makeViewModel(for route: HomeRoute, activeRoutes: [AppRoute]) -> AnyObject {
        switch route {
        case .home:
            HomeViewModel(onSelect: { [weak self] id in
                self?.onNavigate?(.detail(id: id))
            })
        case let .detail(id):
            DetailViewModel(id: id)
        }
    }
}
```

## 3. Write the coordinator

```swift
import Observation

@MainActor
@Observable
final class AppCoordinator: Coordinatable {
    var path: [AppRoute] = []
    var sheet: AppRoute?
    var fullScreenCover: AppRoute?
    let root: AppRoute = .home
    let store = RouteStore<AppRoute>()

    var flows: [any Flow<AppRoute>] { [homeFlow] }

    @ObservationIgnored
    private lazy var homeFlow = HomeFlow()

    func handle(route: AppRoute, from flow: any Flow<AppRoute>) {
        navigate(to: route)   // or intercept, redirect, gate behind auth…
    }
}
```

`navigate(to:)` presents the route using its preferred `presentation`. You also get `present(_:as:)`, `pop()`, `popToRoot()`, `dismiss()`, `replaceStack(with:)`, and the `NavigationAction` enum for message-style APIs.

## 4a. Render with SwiftUI

```swift
struct RootView: View {
    @State private var coordinator = AppCoordinator()

    var body: some View {
        CoordinatorView(coordinator, factory: AppViewFactory(coordinator: coordinator))
    }
}

struct AppViewFactory: ViewFactory {
    let coordinator: AppCoordinator

    @ViewBuilder
    func view(for route: AppRoute) -> some View {
        switch route {
        case .home:
            HomeView(viewModel: coordinator.viewModel(for: route, as: HomeViewModel.self)!)
        case .detail:
            DetailView(viewModel: coordinator.viewModel(for: route, as: DetailViewModel.self)!)
        case .settings:
            SettingsView()
        }
    }
}
```

## 4b. Render with UIKit

```swift
final class AppViewControllerFactory: ViewControllerFactory {
    let coordinator: AppCoordinator
    init(coordinator: AppCoordinator) { self.coordinator = coordinator }

    func viewController(for route: AppRoute) -> UIViewController {
        switch route {
        case .home:
            HomeViewController(viewModel: coordinator.viewModel(for: route, as: HomeViewModel.self)!)
        case .detail:
            DetailViewController(viewModel: coordinator.viewModel(for: route, as: DetailViewModel.self)!)
        case .settings:
            SettingsViewController()
        }
    }
}

let root = CoordinatorViewController(
    coordinator: AppCoordinator(),
    factory: AppViewControllerFactory(coordinator: coordinator)
)
window.rootViewController = root
```

The UIKit renderer mirrors system interactions back into the coordinator: back button / edge swipe trims `path`, pulling a sheet down clears `sheet` — state and screen never drift apart.

## Deep linking

Replace the whole stack in one shot. View models are created **before** the swap, so they can see where the user came from via `activeRoutes`:

```swift
coordinator.replaceStack(with: [.detail(id: 42)])
```

## View model lifecycle

- `coordinator.viewModel(for:as:)` lazily creates the view model through the owning flow on first access and returns the cached one afterwards.
- When a route leaves the screen (pop, dismiss, stack replacement — programmatic or user-driven), its view model is evicted automatically.
- Exactly one flow can own any route: ownership is structural, via each flow's `extract`.

## Known limitations

- One modal slot per kind: a single `sheet` and a single `fullScreenCover` at a time — no stacked or nested modals, and a presented modal has no navigation stack of its own.
- Presenting a route does not dismiss a modal of the other kind first; if both `sheet` and `fullScreenCover` are set, the cover wins in UIKit and the behavior in SwiftUI is whichever the system honors first. Call `dismiss()` before switching modal kinds.
