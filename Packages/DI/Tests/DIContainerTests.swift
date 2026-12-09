import DI
import Testing

// MARK: - Fixtures

private protocol TestService: AnyObject {}
private final class TestServiceImpl: TestService {}

private struct TestValueService {
    let generation: Int
}

private final class Owner {
    @Injected var service: TestService
}

@Suite(.serialized)
final class DIContainerTests {
    init() {
        DIContainer.shared.reset()
    }

    deinit {
        DIContainer.shared.reset()
    }

    // MARK: - Shared scope

    @Test("Shared registration returns the same instance on every resolve.")
    func whenRegisteredAsShared_shouldReturnSameInstance() {
        DIContainer.shared.register(as: TestService.self, configuration: .shared) { TestServiceImpl() }

        let first = DIContainer.shared.resolve(TestService.self)
        let second = DIContainer.shared.resolve(TestService.self)

        #expect(first === second)
    }

    // MARK: - Transient scope

    @Test("Transient registration returns a new instance on every resolve.")
    func whenRegisteredAsTransient_shouldReturnNewInstanceEachResolve() {
        DIContainer.shared.register(as: TestService.self, configuration: .transient) { TestServiceImpl() }

        let first = DIContainer.shared.resolve(TestService.self)
        let second = DIContainer.shared.resolve(TestService.self)

        #expect(first !== second)
    }

    // MARK: - Weak scope

    @Test("Weak registration shares one instance while a strong reference is held.")
    func whenRegisteredAsWeak_shouldShareWhileReferenced() {
        DIContainer.shared.register(as: TestService.self, configuration: .weak) { TestServiceImpl() }

        let held = DIContainer.shared.resolve(TestService.self)
        let second = DIContainer.shared.resolve(TestService.self)

        #expect(held === second)
        withExtendedLifetime(held) {}
    }

    @Test("Weak registration releases the instance once no strong reference remains.")
    func whenRegisteredAsWeak_shouldReleaseWhenUnreferenced() {
        DIContainer.shared.register(as: TestService.self, configuration: .weak) { TestServiceImpl() }

        weak var weakInstance: AnyObject?
        /// Scoped so the resolved instance is not retained past this call.
        func resolveWithoutKeeping() {
            let instance = DIContainer.shared.resolve(TestService.self)
            weakInstance = instance
            #expect(weakInstance != nil)
        }
        resolveWithoutKeeping()

        #expect(weakInstance == nil)

        // A fresh resolve after release starts a new shared instance.
        let rebuilt = DIContainer.shared.resolve(TestService.self)
        let rebuiltAgain = DIContainer.shared.resolve(TestService.self)
        #expect(rebuilt === rebuiltAgain)
        withExtendedLifetime(rebuilt) {}
    }

    @Test("Re-registering a weak service with override discards a still-alive previous instance.")
    func whenWeakServiceReregisteredWithOverride_shouldNotReturnStaleLiveInstance() {
        let original = TestServiceImpl()
        DIContainer.shared.register(as: TestService.self, configuration: .weak) { original }
        // Resolve and keep a strong reference — this is what makes the scenario
        // meaningful: without an explicit strong holder, the weak box would empty
        // on its own and the test would pass for the wrong reason.
        let resolvedOriginal = DIContainer.shared.resolve(TestService.self)
        #expect(resolvedOriginal === original)

        let replacement = TestServiceImpl()
        DIContainer.shared.register(as: TestService.self, configuration: .weak, override: true) { replacement }

        let resolvedAfterOverride = DIContainer.shared.resolve(TestService.self)
        #expect(resolvedAfterOverride === replacement)
        #expect(resolvedAfterOverride !== original)
        withExtendedLifetime(original) {}
    }

    @Test("A value type registered as weak behaves like transient: every resolve invokes the factory.")
    func whenValueTypeRegisteredAsWeak_shouldBehaveLikeTransient() {
        var factoryCallCount = 0
        DIContainer.shared.register(as: TestValueService.self, configuration: .weak) {
            factoryCallCount += 1
            return TestValueService(generation: factoryCallCount)
        }

        let first = DIContainer.shared.resolve(TestValueService.self)
        let second = DIContainer.shared.resolve(TestValueService.self)

        #expect(factoryCallCount == 2)
        #expect(first.generation == 1)
        #expect(second.generation == 2)
    }

    // MARK: - Override

    @Test("Registration without override keeps the first factory.")
    func whenRegisteredTwiceWithoutOverride_shouldKeepFirstFactory() {
        let original = TestServiceImpl()
        let replacement = TestServiceImpl()
        DIContainer.shared.register(as: TestService.self, configuration: .shared) { original }

        DIContainer.shared.register(as: TestService.self, configuration: .shared) { replacement }

        #expect(DIContainer.shared.resolve(TestService.self) === original)
    }

    @Test("Registration with override replaces the factory.")
    func whenRegisteredWithOverride_shouldReplaceFactory() {
        let original = TestServiceImpl()
        let replacement = TestServiceImpl()
        DIContainer.shared.register(as: TestService.self, configuration: .shared) { original }

        DIContainer.shared.register(as: TestService.self, configuration: .shared, override: true) { replacement }

        #expect(DIContainer.shared.resolve(TestService.self) === replacement)
    }

    // MARK: - Named registrations

    @Test("Named registrations of the same type resolve independently.")
    func whenRegisteredWithNames_shouldResolveIndependently() {
        let first = TestServiceImpl()
        let second = TestServiceImpl()
        DIContainer.shared.register(as: TestService.self, name: "first", configuration: .shared) { first }
        DIContainer.shared.register(as: TestService.self, name: "second", configuration: .shared) { second }

        #expect(DIContainer.shared.resolve(TestService.self, name: "first") === first)
        #expect(DIContainer.shared.resolve(TestService.self, name: "second") === second)
    }

    // MARK: - Reset

    @Test("Reset drops all registrations.")
    func whenReset_shouldDropRegistrations() {
        DIContainer.shared.register(as: TestService.self, configuration: .shared) { TestServiceImpl() }

        DIContainer.shared.reset()

        #expect(!DIContainer.shared.isRegistered(TestService.self))
    }

    // MARK: - @Injected memoization

    @Test("Injected resolves once and memoizes for the owner's lifetime.")
    func whenInjectedAccessedTwice_shouldReturnSameInstance() {
        DIContainer.shared.register(as: TestService.self, configuration: .transient) { TestServiceImpl() }
        let owner = Owner()

        let first = owner.service
        let second = owner.service

        #expect(first === second)
    }

    @Test("Two owners with a transient registration get distinct instances.")
    func whenTwoOwnersUseInjected_shouldGetDistinctInstances() {
        DIContainer.shared.register(as: TestService.self, configuration: .transient) { TestServiceImpl() }
        let firstOwner = Owner()
        let secondOwner = Owner()

        #expect(firstOwner.service !== secondOwner.service)
    }

    @Test("Manual injection takes priority over container resolution.")
    func whenManuallyInjected_shouldReturnInjectedValue() {
        DIContainer.shared.register(as: TestService.self, configuration: .transient) { TestServiceImpl() }
        let owner = Owner()
        let manual = TestServiceImpl()

        owner.service = manual

        #expect(owner.service === manual)
        #expect(owner.$service.isOverridden)
    }
}
