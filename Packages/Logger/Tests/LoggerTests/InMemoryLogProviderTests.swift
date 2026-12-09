import Foundation
import Testing
@testable import Logger

@Suite
struct InMemoryLogProviderTests {

    @Test("Logged messages are stored as entries with their level and text.")
    func whenLogged_shouldStoreEntry() {
        let sut = InMemoryLogProvider()

        sut.log(.warning, message: "formatted warning line")

        #expect(sut.entries.count == 1)
        #expect(sut.entries.first?.level == .warning)
        #expect(sut.entries.first?.text == "formatted warning line")
    }

    @Test("Entries are kept in the order they were logged.")
    func whenMultipleLogged_shouldPreserveOrder() {
        let sut = InMemoryLogProvider()

        sut.log(.debug, message: "first")
        sut.log(.info, message: "second")
        sut.log(.error, message: "third")

        #expect(sut.entries.map(\.text) == ["first", "second", "third"])
    }

    @Test("The buffer keeps only the most recent entries up to its capacity.")
    func whenCapacityExceeded_shouldDropOldest() {
        let sut = InMemoryLogProvider(capacity: 3)

        for index in 1 ... 5 {
            sut.log(.info, message: "line \(index)")
        }

        #expect(sut.entries.map(\.text) == ["line 3", "line 4", "line 5"])
    }

    @Test("Clearing removes all stored entries.")
    func whenCleared_shouldEmptyBuffer() {
        let sut = InMemoryLogProvider()
        sut.log(.info, message: "something")

        sut.clear()

        #expect(sut.entries.isEmpty)
    }

    @Test("Concurrent writes from many tasks are all recorded without a data race.")
    func whenLoggedConcurrently_shouldRecordEveryEntry() async {
        let count = 1_000
        // Capacity above the write count so nothing is trimmed — the test is
        // about the lock serializing appends, not the eviction policy.
        let sut = InMemoryLogProvider(capacity: count)

        await withTaskGroup(of: Void.self) { group in
            for index in 0 ..< count {
                group.addTask { sut.log(.info, message: "line \(index)") }
            }
        }

        #expect(sut.entries.count == count)
        let uniqueTexts = Set(sut.entries.map(\.text))
        #expect(uniqueTexts.count == count)
    }
}
