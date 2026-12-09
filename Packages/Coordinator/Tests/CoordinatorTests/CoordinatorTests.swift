import Coordinator
import Observation
import Testing
import UIKit

// MARK: - Fixtures

private enum TestRoute: Route {
    case home
    case list
    case detail(id: Int)
    case modal
    case cover

    var presentation: PresentationStyle {
        switch self {
        case .modal: return .sheet
        case .cover: return .fullScreenCover
        case .home, .list, .detail: return .push
        }
    }
}

private final class TestViewModel {
    let route: TestRoute
    init(route: TestRoute) { self.route = route }
}

@MainActor
private final class TestFlow: Flow {
    var onNavigate: ((TestRoute) -> Void)?

    private(set) var madeRoutes: [TestRoute] = []
    private(set) var activeRoutesAtCreation: [[TestRoute]] = []

    private let owns: (TestRoute) -> Bool

    init(owns: @escaping (TestRoute) -> Bool = { _ in true }) {
        self.owns = owns
    }

    func extract(from route: TestRoute) -> TestRoute? {
        owns(route) ? route : nil
    }

    func makeViewModel(for route: TestRoute, activeRoutes: [TestRoute]) -> AnyObject {
        madeRoutes.append(route)
        activeRoutesAtCreation.append(activeRoutes)
        return TestViewModel(route: route)
    }
}

@MainActor
@Observable
private final class TestCoordinator: Coordinatable {
    var path: [TestRoute] = []
    var sheet: TestRoute?
    var fullScreenCover: TestRoute?
    let root: TestRoute = .home

    let store = RouteStore<TestRoute>()

    var flows: [any Flow<TestRoute>] { registeredFlows }

    @ObservationIgnored
    var registeredFlows: [any Flow<TestRoute>] = []

    @ObservationIgnored
    private(set) var handledRoutes: [TestRoute] = []

    @ObservationIgnored
    private(set) var handledFlowIDs: [ObjectIdentifier] = []

    func handle(route: TestRoute, from flow: any Flow<TestRoute>) {
        handledRoutes.append(route)
        handledFlowIDs.append(ObjectIdentifier(flow))
    }
}

// MARK: - RouteStore

@MainActor
struct RouteStoreTests {

    @Test("Stored value is readable back with a typed subscript.")
    func whenValueStored_shouldReadBackTyped() {
        let store = RouteStore<TestRoute>()
        let vm = TestViewModel(route: .list)

        store[.list] = vm

        #expect(store[.list, as: TestViewModel.self] === vm)
    }

    @Test("Typed read with a wrong type returns nil.")
    func whenReadWithWrongType_shouldReturnNil() {
        let store = RouteStore<TestRoute>()
        store[.list] = TestViewModel(route: .list)

        #expect(store[.list, as: TestFlow.self] == nil)
    }

    @Test("Evict keeps only entries whose routes are active.")
    func whenEvicted_shouldKeepOnlyActiveRoutes() {
        let store = RouteStore<TestRoute>()
        store[.list] = TestViewModel(route: .list)
        store[.detail(id: 1)] = TestViewModel(route: .detail(id: 1))

        store.evict(keeping: [.list])

        #expect(store[.list] != nil)
        #expect(store[.detail(id: 1)] == nil)
    }

    @Test("contains(where:) matches stored route keys.")
    func whenQueried_shouldMatchStoredKeys() {
        let store = RouteStore<TestRoute>()
        store[.detail(id: 7)] = TestViewModel(route: .detail(id: 7))

        #expect(store.contains { if case .detail = $0 { return true }; return false })
        #expect(!store.contains { $0 == .list })
    }

    @Test("removeAll empties the store.")
    func whenRemoveAll_shouldEmptyStore() {
        let store = RouteStore<TestRoute>()
        store[.list] = TestViewModel(route: .list)

        store.removeAll()

        #expect(store[.list] == nil)
    }
}

// MARK: - Coordinatable

@MainActor
struct CoordinatableTests {

    private func makeSUT(flows: [TestFlow]? = nil) -> (TestCoordinator, TestFlow) {
        let coordinator = TestCoordinator()
        let flow = flows?.first ?? TestFlow()
        coordinator.registeredFlows = flows ?? [flow]
        return (coordinator, flow)
    }

    // MARK: Present / navigate

    @Test("Navigate with a push route appends to the path and stores the view model.")
    func whenNavigatePush_shouldAppendAndStoreViewModel() {
        let (sut, flow) = makeSUT()

        sut.navigate(to: .list)

        #expect(sut.path == [.list])
        #expect(flow.madeRoutes == [.list])
        #expect(sut.store[.list, as: TestViewModel.self] != nil)
    }

    @Test("View model is created BEFORE the stack changes — it sees the old active routes.")
    func whenNavigate_viewModelShouldSeePreChangeActiveRoutes() {
        let (sut, flow) = makeSUT()

        sut.navigate(to: .list)

        // At creation time the path was still empty — only root was active.
        #expect(flow.activeRoutesAtCreation == [[.home]])
    }

    @Test("Navigate with a sheet route sets the sheet and leaves the path alone.")
    func whenNavigateSheet_shouldSetSheet() {
        let (sut, _) = makeSUT()

        sut.navigate(to: .modal)

        #expect(sut.sheet == .modal)
        #expect(sut.path.isEmpty)
    }

    @Test("Navigate with a full-screen-cover route sets the cover and leaves the path alone.")
    func whenNavigateFullScreenCover_shouldSetCover() {
        let (sut, _) = makeSUT()

        sut.navigate(to: .cover)

        #expect(sut.fullScreenCover == .cover)
        #expect(sut.path.isEmpty)
    }

    // MARK: Materialize

    @Test("Materialize is idempotent — the flow is asked only once per route.")
    func whenMaterializedTwice_shouldCreateOnce() {
        let (sut, flow) = makeSUT()

        sut.materialize(.list)
        sut.materialize(.list)

        #expect(flow.madeRoutes == [.list])
    }

    @Test("Only the owning flow is asked to build the view model.")
    func whenMultipleFlows_shouldDispatchToOwner() {
        let listFlow = TestFlow(owns: { $0 == .list })
        let detailFlow = TestFlow(owns: { if case .detail = $0 { return true }; return false })
        let (sut, _) = makeSUT(flows: [listFlow, detailFlow])

        sut.materialize(.detail(id: 1))

        #expect(listFlow.madeRoutes.isEmpty)
        #expect(detailFlow.madeRoutes == [.detail(id: 1)])
    }

    @Test("viewModel(for:as:) lazily creates on first access.")
    func whenViewModelRequested_shouldCreateLazily() {
        let (sut, flow) = makeSUT()

        let vm = sut.viewModel(for: .list, as: TestViewModel.self)

        #expect(vm?.route == .list)
        #expect(flow.madeRoutes == [.list])
    }

    // MARK: syncStore

    @Test("syncStore evicts view models whose routes left the navigation state.")
    func whenRouteLeavesPath_syncStoreShouldEvictItsViewModel() {
        let (sut, _) = makeSUT()
        sut.navigate(to: .list)
        sut.navigate(to: .detail(id: 1))

        sut.path = [.list]   // simulate pop (system back mutates path directly)
        sut.syncStore()

        #expect(sut.store[.detail(id: 1)] == nil)
        #expect(sut.store[.list] != nil)
    }

    @Test("syncStore never evicts the root view model.")
    func whenPathEmpty_syncStoreShouldKeepRoot() {
        let (sut, _) = makeSUT()
        sut.materialize(.home)

        sut.syncStore()

        #expect(sut.store[.home] != nil)
    }

    @Test("A dismissed sheet's view model is evicted on sync.")
    func whenSheetDismissed_syncStoreShouldEvictItsViewModel() {
        let (sut, _) = makeSUT()
        sut.navigate(to: .modal)
        #expect(sut.store[.modal] != nil)

        sut.dismiss()
        sut.syncStore()

        #expect(sut.store[.modal] == nil)
    }

    // MARK: replaceStack

    @Test("replaceStack replaces the whole path at once.")
    func whenStackReplaced_shouldSwapPath() {
        let (sut, _) = makeSUT()
        sut.navigate(to: .list)

        sut.replaceStack(with: [.detail(id: 7)])

        #expect(sut.path == [.detail(id: 7)])
    }

    @Test("replaceStack materializes BEFORE the swap — new view models see where the user came from.")
    func whenStackReplaced_viewModelsShouldSeePreSwapRoutes() {
        let (sut, flow) = makeSUT()
        sut.navigate(to: .list)

        sut.replaceStack(with: [.detail(id: 7)])

        // The detail view model was created while .list was still active.
        #expect(flow.activeRoutesAtCreation.last == [.home, .list])
    }

    // MARK: connectFlows

    @Test("connectFlows wires flow emissions into handle(route:from:).")
    func whenFlowEmits_shouldReachHandleWithTheEmittingFlow() {
        let (sut, flow) = makeSUT()
        sut.connectFlows()

        flow.onNavigate?(.list)

        #expect(sut.handledRoutes == [.list])
        #expect(sut.handledFlowIDs == [ObjectIdentifier(flow)])
    }

    // MARK: Stack operations

    @Test("pop removes the last route; on an empty path it is a safe no-op.")
    func whenPop_shouldRemoveLastAndBeSafeOnEmpty() {
        let (sut, _) = makeSUT()
        sut.navigate(to: .list)

        sut.pop()
        #expect(sut.path.isEmpty)

        sut.pop()
        #expect(sut.path.isEmpty)
    }

    @Test("popToRoot clears the whole path.")
    func whenPopToRoot_shouldClearPath() {
        let (sut, _) = makeSUT()
        sut.navigate(to: .list)
        sut.navigate(to: .detail(id: 1))

        sut.popToRoot()

        #expect(sut.path.isEmpty)
    }
}

// MARK: - UIKit renderer

@MainActor
private struct TestViewControllerFactory: ViewControllerFactory {
    func viewController(for route: TestRoute) -> UIViewController {
        UIViewController()
    }
}

@MainActor
struct CoordinatorViewControllerTests {

    private func makeSUT() -> (CoordinatorViewController<TestCoordinator, TestViewControllerFactory>, TestCoordinator) {
        let coordinator = TestCoordinator()
        coordinator.registeredFlows = [TestFlow()]
        let sut = CoordinatorViewController(coordinator: coordinator, factory: TestViewControllerFactory())
        return (sut, coordinator)
    }

    @Test("System back trims the coordinator path to match the shown stack.")
    func whenSystemBackPops_shouldTrimPath() {
        let (sut, coordinator) = makeSUT()
        coordinator.path = [.list, .detail(id: 1)]

        // Simulate the delegate callback after a system back: only root + .list remain on screen.
        let shown = UINavigationController()
        shown.setViewControllers([UIViewController(), UIViewController()], animated: false)
        sut.navigationController(shown, didShow: shown.viewControllers.last!, animated: false)

        #expect(coordinator.path == [.list])
    }

    @Test("A programmatic pop does not re-trim the already-updated path.")
    func whenPopAlreadyReflected_shouldLeavePathAlone() {
        let (sut, coordinator) = makeSUT()
        coordinator.path = [.list]

        let shown = UINavigationController()
        shown.setViewControllers([UIViewController(), UIViewController()], animated: false)
        sut.navigationController(shown, didShow: shown.viewControllers.last!, animated: false)

        #expect(coordinator.path == [.list])
    }

    @Test("Interactive sheet dismissal clears the coordinator's modal state.")
    func whenSheetPulledDown_shouldClearModalState() {
        let (sut, coordinator) = makeSUT()
        coordinator.sheet = .modal

        sut.presentationControllerDidDismiss(
            UIPresentationController(presentedViewController: UIViewController(), presenting: nil)
        )

        #expect(coordinator.sheet == nil)
        #expect(coordinator.fullScreenCover == nil)
    }
}
