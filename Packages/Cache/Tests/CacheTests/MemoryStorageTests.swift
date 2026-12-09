import Cache
import Testing

@Suite("MemoryStorage")
struct MemoryStorageTests {
    @Test("Round-trips a stored value")
    func roundTrip() {
        let storage = MemoryStorage()
        storage.insert(42, forKey: "answer")
        #expect(storage.value(forKey: "answer") as? Int == 42)
    }

    @Test("Starts empty and tracks emptiness")
    func emptiness() {
        let storage = MemoryStorage()
        #expect(storage.isEmpty())

        storage.insert("x", forKey: "k")
        #expect(storage.isEmpty() == false)
    }

    @Test("Overwrites an existing key")
    func overwrite() {
        let storage = MemoryStorage()
        storage.insert(1, forKey: "k")
        storage.insert(2, forKey: "k")
        #expect(storage.value(forKey: "k") as? Int == 2)
    }

    @Test("removeValue drops one key")
    func removeValue() {
        let storage = MemoryStorage()
        storage.insert(1, forKey: "a")
        storage.insert(2, forKey: "b")

        storage.removeValue(forKey: "a")

        #expect(storage.value(forKey: "a") == nil)
        #expect(storage.value(forKey: "b") as? Int == 2)
    }

    @Test("removeAll clears everything")
    func removeAll() {
        let storage = MemoryStorage()
        storage.insert(1, forKey: "a")
        storage.insert(2, forKey: "b")

        storage.removeAll()

        #expect(storage.isEmpty())
    }
}
