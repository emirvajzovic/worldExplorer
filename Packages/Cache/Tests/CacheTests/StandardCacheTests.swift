import Cache
import CacheMocks
import Testing

@Suite("StandardCache")
struct StandardCacheTests {
    @Test("Stores and returns a value of the requested type")
    func insertAndRetrieve() async {
        let cache = StandardCache()

        await cache.insert(42, forKey: "answer")

        let value: Int? = await cache.value(forKey: "answer")
        #expect(value == 42)
    }

    @Test("Missing keys return nil")
    func missingKey() async {
        let cache = StandardCache()
        let value: Int? = await cache.value(forKey: "nope")
        #expect(value == nil)
    }

    @Test("Reading with the wrong type returns nil")
    func typeMismatch() async {
        let cache = StandardCache()
        await cache.insert(42, forKey: "answer")

        let value: String? = await cache.value(forKey: "answer")
        #expect(value == nil)
    }

    @Test("Inserting the same key replaces the previous value")
    func overwrite() async {
        let cache = StandardCache()
        await cache.insert("first", forKey: "key")
        await cache.insert("second", forKey: "key")

        let value: String? = await cache.value(forKey: "key")
        #expect(value == "second")
    }

    @Test("isEmpty reflects contents")
    func isEmpty() async {
        let cache = StandardCache()
        #expect(await cache.isEmpty())

        await cache.insert(1, forKey: "one")
        #expect(await cache.isEmpty() == false)
    }

    @Test("removeValue drops a single entry")
    func removeValue() async {
        let cache = StandardCache()
        await cache.insert(1, forKey: "one")
        await cache.insert(2, forKey: "two")

        await cache.removeValue(forKey: "one")

        let one: Int? = await cache.value(forKey: "one")
        let two: Int? = await cache.value(forKey: "two")
        #expect(one == nil)
        #expect(two == 2)
    }

    @Test("removeAll empties the cache")
    func removeAll() async {
        let cache = StandardCache()
        await cache.insert(1, forKey: "one")
        await cache.insert(2, forKey: "two")

        await cache.removeAll()

        #expect(await cache.isEmpty())
    }

    // MARK: - Policy integration

    @Test("A value is hidden once its policy reports it expired")
    func expiredValueIsHidden() async {
        let policy = CachePolicyMock()
        policy.isItemExpiredReturnValue = true
        let cache = StandardCache(policy: policy)

        await cache.insert(42, forKey: "answer")

        let value: Int? = await cache.value(forKey: "answer")
        #expect(value == nil)
    }

    @Test("A value survives while its policy reports it fresh")
    func freshValueSurvives() async {
        let policy = CachePolicyMock()
        policy.isItemExpiredReturnValue = false
        let cache = StandardCache(policy: policy)

        await cache.insert(42, forKey: "answer")

        let value: Int? = await cache.value(forKey: "answer")
        #expect(value == 42)
    }

    @Test("Real TTL policy expires a value after its window")
    func ttlExpiry() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 0.05))
        await cache.insert("hi", forKey: "greeting")

        try await Task.sleep(nanoseconds: 150_000_000) // 0.15s

        let value: String? = await cache.value(forKey: "greeting")
        #expect(value == nil)
    }

    @Test("Without a policy, values never expire")
    func noPolicyNeverExpires() async throws {
        let cache = StandardCache()
        await cache.insert("hi", forKey: "greeting")

        try await Task.sleep(nanoseconds: 50_000_000)

        let value: String? = await cache.value(forKey: "greeting")
        #expect(value == "hi")
    }

    // MARK: - Concurrency

    @Test("Concurrent writes from many tasks are serialized safely")
    func concurrentWritesAreSafe() async {
        let cache = StandardCache()
        let count = 1_000

        await withTaskGroup(of: Void.self) { group in
            for i in 0 ..< count {
                group.addTask { await cache.insert(i, forKey: "key-\(i)") }
            }
        }

        for i in 0 ..< count {
            let value: Int? = await cache.value(forKey: "key-\(i)")
            #expect(value == i)
        }
    }

    @Test("Interleaved reads and writes on one key never crash")
    func concurrentReadWriteSameKey() async {
        let cache = StandardCache()

        await withTaskGroup(of: Void.self) { group in
            for i in 0 ..< 500 {
                group.addTask { await cache.insert(i, forKey: "shared") }
                group.addTask { let _: Int? = await cache.value(forKey: "shared") }
            }
        }

        let value: Int? = await cache.value(forKey: "shared")
        #expect(value != nil)
    }
}
