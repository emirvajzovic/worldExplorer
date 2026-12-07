import Foundation
import OSLog

public enum DependencyScope {
    case singleton
    case transient
    case weak
}

public struct DependencyConfiguration {
    let scope: DependencyScope

    /// Construction is private so only the presets below are representable.
    private init(scope: DependencyScope) {
        self.scope = scope
    }

    /// One instance for the whole app lifetime.
    public static let shared = DependencyConfiguration(scope: .singleton)
    /// New instance on every resolve; the container never caches it — the
    /// resolver owns the instance and its lifetime.
    public static let transient = DependencyConfiguration(scope: .transient)
    /// Shared while at least one strong reference to the resolved instance
    /// exists; once every strong reference is gone the container lets it go and
    /// the next resolve creates a fresh one. Reference types only — value types
    /// cannot be shared weakly, so they behave as `.transient` here.
    public static let weak = DependencyConfiguration(scope: .weak)
}

private struct DependencyRegistration {
    let factory: () -> Any
    let configuration: DependencyConfiguration
    var cachedInstance: Any?

    init(factory: @escaping () -> Any, configuration: DependencyConfiguration) {
        self.factory = factory
        self.configuration = configuration
        cachedInstance = nil
    }
}

/// Holds a weak reference to a resolved instance so the container can share it
/// while another owner keeps it alive, without extending its lifetime itself.
private final class WeakInstanceBox {
    weak var value: AnyObject?
    init(_ value: AnyObject?) {
        self.value = value
    }
}

public final class DIContainer: @unchecked Sendable {
    /// The ambient container. Task-local so a scope (e.g. one test) can bind
    /// its own instance via `DIContainer.$shared.withValue(_:)`; every parallel
    /// task then sees its own container instead of racing on one global. In the
    /// running app nobody binds it, so all code shares the single default.
    @TaskLocal public static var shared = DIContainer()
    private var registrations: [String: DependencyRegistration] = [:]
    private var weakInstances: [String: WeakInstanceBox] = [:]
    /// Serial queue: every public entry point mutates or reads state that a
    /// mutation may race with, so all access is serialized. A concurrent queue
    /// with barriers would serialize the hot path (resolve caches singletons)
    /// anyway, while pretending otherwise.
    private let queue = DispatchQueue(label: "com.di.container")

    /// Production code must go through ``shared`` — a hand-rolled container
    /// starts empty and fatalErrors on the first resolve. Construction is
    /// `package` so only DI-package targets (the test-support trait) can
    /// create fresh instances.
    package init() {}

    private func makeKey<Service>(_ type: Service.Type, name: String?) -> String {
        let typeKey = String(describing: type)
        guard let name, !name.isEmpty else { return typeKey }
        return "\(typeKey)#\(name)"
    }

    public func register<Service>(
        as type: Service.Type,
        name: String? = nil,
        configuration: DependencyConfiguration = .shared,
        override: Bool = false,
        factory: @escaping () -> Service
    ) {
        let key = makeKey(type, name: name)

        queue.sync {
            if !override, registrations[key] != nil {
                return
            }

            registrations[key] = DependencyRegistration(factory: factory, configuration: configuration)
            // A new registration supersedes any instance shared under this key.
            weakInstances[key] = nil
        }
    }

    public func isRegistered<Service>(_ type: Service.Type, name: String? = nil) -> Bool {
        let key = makeKey(type, name: name)
        return queue.sync { registrations[key] != nil }
    }

    public func resolve<Service>(_ type: Service.Type, name: String? = nil) -> Service {
        let key = makeKey(type, name: name)

        return queue.sync {
            guard var registration = registrations[key] else {
                fatalError("Dependency \(key) not registered.")
            }

            switch registration.configuration.scope {
            case .singleton:
                if let cached = registration.cachedInstance as? Service {
                    return cached
                }

                let instance = registration.factory()
                guard let typedInstance = instance as? Service else {
                    fatalError("Factory failed to create instance of type \(key)")
                }

                registration.cachedInstance = typedInstance
                registrations[key] = registration
                return typedInstance

            case .transient:
                let instance = registration.factory()
                guard let typedInstance = instance as? Service else {
                    fatalError("Factory failed to create instance of type \(key)")
                }
                return typedInstance

            case .weak:
                if let live = weakInstances[key]?.value as? Service {
                    return live
                }

                let instance = registration.factory()
                guard let typedInstance = instance as? Service else {
                    fatalError("Factory failed to create instance of type \(key)")
                }

                // The container keeps only a weak reference: the resolver is
                // the owner, and once every owner is gone the instance is
                // released and the next resolve builds a fresh one.
                weakInstances[key] = WeakInstanceBox(typedInstance as AnyObject)
                return typedInstance
            }
        }
    }

    /// Drops every registration and every cached instance. Applied synchronously.
    public func reset() {
        queue.sync {
            registrations.removeAll()
            weakInstances.removeAll()
        }
    }
}

/// Resolves the dependency lazily on first access and memoizes it for the
/// owner's lifetime — with a `.transient` registration each owner gets its own
/// instance, released automatically when the owner deallocates.
///
/// - Important: For a `.weak` dependency the owner memoizing the instance is
///   exactly the strong reference that defines its lifetime, so resolving in an
///   initializer (constructor default or `@Injected`) is the intended usage.
@propertyWrapper public struct Injected<T> {
    /// Reference-type storage so the nonmutating getter can memoize. The box is
    /// owned by the enclosing object, so the resolved instance lives exactly as
    /// long as its owner.
    private final class Storage {
        var override: T?
        var resolved: T?
    }

    private let storage = Storage()
    private let container: DIContainer
    private let name: String?
    private let logOverrides: Bool

    public var wrappedValue: T {
        get {
            if let overridden = storage.override {
                if logOverrides {
                    #if DEBUG
                        Logger(subsystem: "com.di", category: "Injected").debug("Using manually injected value for \(String(describing: T.self))")
                    #endif
                }
                return overridden
            }

            if let resolved = storage.resolved {
                return resolved
            }

            let resolved = container.resolve(T.self, name: name)
            storage.resolved = resolved
            return resolved
        }
        nonmutating set {
            if logOverrides {
                #if DEBUG
                    Logger(subsystem: "com.di", category: "Injected").debug("Manually injecting value for \(String(describing: T.self))")
                #endif
            }
            storage.override = newValue
        }
    }

    public var projectedValue: InjectedValue<T> {
        InjectedValue(
            isOverridden: storage.override != nil,
            resolve: { container.resolve(T.self, name: name) }
        )
    }

    public init(
        container: DIContainer = .shared,
        name: String? = nil,
        logOverrides: Bool = false
    ) {
        self.container = container
        self.name = name
        self.logOverrides = logOverrides
    }
}

public struct InjectedValue<T> {
    public let isOverridden: Bool
    private let resolve: () -> T

    init(isOverridden: Bool, resolve: @escaping () -> T) {
        self.isOverridden = isOverridden
        self.resolve = resolve
    }

    public func forceResolve() -> T {
        resolve()
    }
}
