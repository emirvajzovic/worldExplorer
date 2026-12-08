import SwiftData

/// A concurrency-safe door to a SwiftData store.
///
/// Persistent models are not `Sendable`, so they never leave the provider:
/// the caller passes a closure that works with the `ModelContext` and returns
/// plain `Sendable` values (domain models, counts, identifiers).
///
/// ```swift
/// let titles = try await database.read { context in
///     try context.fetch(FetchDescriptor<NoteEntity>()).map(\.title)
/// }
///
/// try await database.write { context in
///     context.insert(NoteEntity(title: "Hello"))
/// }
/// ```
///
/// - SeeAlso: ``StandardDatabaseProvider`` for the default implementation.
public protocol DatabaseProvider: Sendable {
    /// Runs `body` with the store's context and returns what it returns.
    /// Changes made in `body` are not saved; use ``write(_:)`` for those.
    ///
    /// Throws ``DatabaseError`` when the store cannot be opened, or whatever
    /// `body` throws.
    func read<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) async throws -> T

    /// Runs `body` with the store's context, then saves. When `body` or the
    /// save throws, every change `body` made is discarded.
    ///
    /// Throws ``DatabaseError`` when the store cannot be opened, or whatever
    /// `body` or the save throws.
    @discardableResult
    func write<T: Sendable>(_ body: @Sendable (ModelContext) throws -> T) async throws -> T
}
