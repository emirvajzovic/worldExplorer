import UIKit

@MainActor
public final class CoordinatorViewController<C: Coordinatable, F: ViewControllerFactory>: UINavigationController,
    UINavigationControllerDelegate, UIAdaptivePresentationControllerDelegate
    where C.RouteType == F.RouteType
{
    private let coordinator: C
    private let factory: F
    private var cache: [C.RouteType: UIViewController] = [:]
    private var presentedByCoordinator: UIViewController?

    public init(coordinator: C, factory: F) {
        self.coordinator = coordinator
        self.factory = factory
        super.init(nibName: nil, bundle: nil)
        delegate = self
        coordinator.connectFlows()
        setViewControllers([viewController(for: coordinator.root)], animated: false)
        observe()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Observation

    private func observe() {
        // A MainActor-isolated function value is Sendable regardless of its
        // captures, so handing it to the nonisolated onChange closure avoids
        // dragging the generic metatypes across the isolation boundary.
        let resubscribe: @MainActor () -> Void = { [weak self] in
            self?.observe()
        }
        withObservationTracking {
            syncStack(path: coordinator.path)
            syncModal(sheet: coordinator.sheet, fullScreenCover: coordinator.fullScreenCover)
            coordinator.syncStore()
        } onChange: {
            Task { @MainActor in
                resubscribe()
            }
        }
    }

    // MARK: - Stack sync

    private func syncStack(path: [C.RouteType]) {
        let desiredRoutes = [coordinator.root] + path
        let desiredVCs = desiredRoutes.map { viewController(for: $0) }
        guard desiredVCs != viewControllers else { return }
        setViewControllers(desiredVCs, animated: true)
        pruneCache(keeping: Set(desiredRoutes))
    }

    // MARK: - Modal sync

    private func syncModal(sheet: C.RouteType?, fullScreenCover: C.RouteType?) {
        if let route = fullScreenCover ?? sheet {
            let vc = viewController(for: route)
            guard vc !== presentedByCoordinator else { return }
            vc.modalPresentationStyle = fullScreenCover != nil ? .fullScreen : .pageSheet
            vc.presentationController?.delegate = self
            dismiss(animated: false) {
                self.present(vc, animated: true)
                self.presentedByCoordinator = vc
            }
        } else if presentedByCoordinator != nil {
            dismiss(animated: true)
            presentedByCoordinator = nil
        }
    }

    // MARK: - System navigation

    /// System back (button or edge swipe) pops the stack without going through
    /// the coordinator — mirror the change back into `path` so state stays in sync.
    public func navigationController(
        _ navigationController: UINavigationController,
        didShow viewController: UIViewController,
        animated: Bool
    ) {
        let shownCount = navigationController.viewControllers.count
        let expectedCount = coordinator.path.count + 1
        guard shownCount < expectedCount else { return }
        coordinator.path.removeLast(expectedCount - shownCount)
        pruneCache(keeping: Set([coordinator.root] + coordinator.path))
    }

    /// Interactive sheet dismissal never reaches the coordinator — clear the
    /// modal state so it matches what is on screen.
    public func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        presentedByCoordinator = nil
        coordinator.sheet = nil
        coordinator.fullScreenCover = nil
    }

    // MARK: - Cache

    private func viewController(for route: C.RouteType) -> UIViewController {
        if let cached = cache[route] {
            return cached
        }
        let vc = factory.viewController(for: route)
        cache[route] = vc
        return vc
    }

    private func pruneCache(keeping active: Set<C.RouteType>) {
        cache = cache.filter { active.contains($0.key) }
    }
}
