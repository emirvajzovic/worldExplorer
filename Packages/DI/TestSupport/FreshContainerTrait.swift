import DI
import Testing

/// Binds a fresh ``DIContainer`` for the duration of each test, so suites can
/// run in parallel without racing on one global container. `isRecursive` makes
/// a suite-level `@Suite(.freshContainer)` apply the scope to every test in the
/// suite (not just once around the suite).
///
/// Lives in the DI package because ``DIContainer``'s initializer is `package`
/// scoped — production code goes through ``DIContainer/shared`` and can never
/// construct an empty container by accident.
public struct FreshContainerTrait: TestTrait, SuiteTrait, TestScoping {
    public var isRecursive: Bool {
        true
    }

    public func provideScope(
        for _: Test,
        testCase _: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await DIContainer.$shared.withValue(DIContainer()) {
            try await function()
        }
    }
}

public extension Trait where Self == FreshContainerTrait {
    /// Runs each test with its own ``DIContainer`` instance, isolating the
    /// container across parallel suites.
    static var freshContainer: Self {
        FreshContainerTrait()
    }
}
