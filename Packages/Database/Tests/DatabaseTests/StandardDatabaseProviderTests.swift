import Database
import Foundation
import SwiftData
import Testing

@Suite("StandardDatabaseProvider")
struct StandardDatabaseProviderTests {
    @Test("A new store is empty")
    func startsEmpty() async throws {
        let sut = makeSUT()

        #expect(try await texts(in: sut) == [])
    }

    @Test("What is written can be read")
    func writeThenRead() async throws {
        let sut = makeSUT()

        try await sut.write { context in
            context.insert(NoteEntity(id: "a", text: "first"))
            context.insert(NoteEntity(id: "b", text: "second"))
        }

        #expect(try await texts(in: sut) == ["first", "second"])
    }

    @Test("write returns what its closure returns")
    func writeReturnsAValue() async throws {
        let sut = makeSUT()

        let count = try await sut.write { context in
            context.insert(NoteEntity(id: "a", text: "first"))
            return 1
        }

        #expect(count == 1)
    }

    @Test("A write whose closure throws saves nothing")
    func throwingWriteSavesNothing() async throws {
        let sut = makeSUT()
        try await sut.write { $0.insert(NoteEntity(id: "a", text: "kept")) }

        await #expect(throws: Failure.self) {
            try await sut.write { context in
                context.insert(NoteEntity(id: "b", text: "dropped"))
                throw Failure()
            }
        }

        #expect(try await texts(in: sut) == ["kept"])
    }

    @Test("Inserting a model with a taken unique value replaces the stored one")
    func uniqueAttributeUpserts() async throws {
        let sut = makeSUT()
        try await sut.write { $0.insert(NoteEntity(id: "a", text: "old")) }

        try await sut.write { $0.insert(NoteEntity(id: "a", text: "new")) }

        #expect(try await texts(in: sut) == ["new"])
    }

    @Test("A deleted model is gone")
    func delete() async throws {
        let sut = makeSUT()
        try await sut.write { context in
            context.insert(NoteEntity(id: "a", text: "first"))
            context.insert(NoteEntity(id: "b", text: "second"))
        }

        try await sut.write { context in
            try context.delete(model: NoteEntity.self, where: #Predicate { $0.id == "a" })
        }

        #expect(try await texts(in: sut) == ["second"])
    }

    @Test("Two in-memory stores do not share data")
    func memoryStoresAreSeparate() async throws {
        let first = makeSUT()
        let second = makeSUT()

        try await first.write { $0.insert(NoteEntity(id: "a", text: "first")) }

        #expect(try await texts(in: second) == [])
    }

    @Test("A store on disk is seen by a second provider with the same name")
    func diskStoreSurvivesANewProvider() async throws {
        let name = "tests.\(UUID().uuidString)"
        defer { removeStore(named: name) }
        let first = StandardDatabaseProvider(models: [NoteEntity.self], storage: .disk(name: name))
        try await first.write { $0.insert(NoteEntity(id: "a", text: "saved")) }

        let second = StandardDatabaseProvider(models: [NoteEntity.self], storage: .disk(name: name))

        #expect(try await texts(in: second) == ["saved"])
    }

    @Test("Many concurrent writes all land")
    func concurrentWrites() async throws {
        let sut = makeSUT()

        try await withThrowingTaskGroup(of: Void.self) { group in
            for index in 0 ..< 100 {
                group.addTask {
                    try await sut.write { $0.insert(NoteEntity(id: "\(index)", text: "note")) }
                }
            }
            try await group.waitForAll()
        }

        #expect(try await texts(in: sut).count == 100)
    }

    // MARK: - Helpers

    private struct Failure: Error {}

    private func makeSUT() -> StandardDatabaseProvider {
        StandardDatabaseProvider(models: [NoteEntity.self], storage: .memory)
    }

    /// The texts of the stored notes, in the order of their ids.
    private func texts(in database: StandardDatabaseProvider) async throws -> [String] {
        try await database.read { context in
            let descriptor = FetchDescriptor<NoteEntity>(sortBy: [SortDescriptor(\.id)])
            return try context.fetch(descriptor).map(\.text)
        }
    }

    private func removeStore(named name: String) {
        let directory = URL.applicationSupportDirectory
        for suffix in ["store", "store-shm", "store-wal"] {
            try? FileManager.default.removeItem(at: directory.appending(path: "\(name).\(suffix)"))
        }
    }
}
