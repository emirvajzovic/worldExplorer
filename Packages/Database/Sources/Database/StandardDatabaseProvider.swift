import Foundation
import SwiftData

/// The default ``DatabaseProvider``, backed by a SwiftData `ModelContainer`.
///
/// The store is opened on first use, not when the provider is created, so
/// creating one never throws and costs nothing: a failure to open surfaces
/// from ``read(_:)`` or ``write(_:)`` as ``DatabaseError/unavailable(reason:)``.
///
/// All work runs on one model actor, so reads and writes from any number of
/// tasks are serialized.
///
/// ```swift
/// let database = StandardDatabaseProvider(
///     models: [NoteEntity.self],
///     storage: .disk(name: "Notes")
/// )
/// ```
public actor StandardDatabaseProvider: DatabaseProvider {
    private let models: [any PersistentModel.Type]
    private let storage: DatabaseStorage
    private var worker: DatabaseWorker?

    /// Create a provider.
    ///
    /// - Parameters:
    ///   - models: Every model type the store holds.
    ///   - storage: Where the data is kept.
    public init(models: [any PersistentModel.Type], storage: DatabaseStorage) {
        self.models = models
        self.storage = storage
    }

    public func read<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) async throws -> T {
        try await openedWorker().read(body)
    }

    @discardableResult
    public func write<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) async throws -> T {
        try await openedWorker().write(body)
    }

    private func openedWorker() throws -> DatabaseWorker {
        if let worker { return worker }

        let schema = Schema(models)
        let configuration = switch storage {
        case let .disk(name):
            ModelConfiguration(name, schema: schema)
        case .memory:
            // A name of its own keeps two in-memory stores apart.
            ModelConfiguration(UUID().uuidString, schema: schema, isStoredInMemoryOnly: true)
        }

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let opened = DatabaseWorker(modelContainer: container)
            worker = opened
            return opened
        } catch {
            throw DatabaseError.unavailable(reason: String(describing: error))
        }
    }
}

/// Owns the context: every closure runs here, one at a time.
@ModelActor
private actor DatabaseWorker {
    func read<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) throws -> T {
        try body(modelContext)
    }

    func write<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) throws -> T {
        do {
            let result = try body(modelContext)
            try modelContext.save()
            return result
        } catch {
            modelContext.rollback()
            throw error
        }
    }
}
