import Cache
import Foundation
import Testing

@Suite("TTLPolicy")
struct TTLPolicyTests {
    @Test("An untracked key is treated as expired")
    func unknownKeyExpired() {
        let policy = TTLPolicy(ttl: 100)
        #expect(policy.isItemExpired(forKey: "missing", entryDate: Date()))
    }

    @Test("A freshly inserted key is not expired")
    func freshKeyIsAlive() {
        let policy = TTLPolicy(ttl: 100)
        policy.itemInserted(forKey: "k")
        #expect(policy.isItemExpired(forKey: "k", entryDate: Date()) == false)
    }

    @Test("A key expires after the TTL window")
    func expiresAfterWindow() async throws {
        let policy = TTLPolicy(ttl: 0.05)
        policy.itemInserted(forKey: "k")

        try await Task.sleep(nanoseconds: 150_000_000)

        #expect(policy.isItemExpired(forKey: "k", entryDate: Date()))
    }

    @Test("removeItem forgets a key")
    func removeItem() {
        let policy = TTLPolicy(ttl: 100)
        policy.itemInserted(forKey: "k")
        policy.removeItem(forKey: "k")
        #expect(policy.isItemExpired(forKey: "k", entryDate: Date()))
    }

    @Test("removeAll forgets every key")
    func removeAll() {
        let policy = TTLPolicy(ttl: 100)
        policy.itemInserted(forKey: "a")
        policy.itemInserted(forKey: "b")
        policy.removeAll()
        #expect(policy.isItemExpired(forKey: "a", entryDate: Date()))
        #expect(policy.isItemExpired(forKey: "b", entryDate: Date()))
    }
}

@Suite("TTIPolicy")
struct TTIPolicyTests {
    @Test("An untracked key is treated as expired")
    func unknownKeyExpired() {
        let policy = TTIPolicy(tti: 100)
        #expect(policy.isItemExpired(forKey: "missing", entryDate: Date()))
    }

    @Test("A freshly inserted key is not expired")
    func freshKeyIsAlive() {
        let policy = TTIPolicy(tti: 100)
        policy.itemInserted(forKey: "k")
        #expect(policy.isItemExpired(forKey: "k", entryDate: Date()) == false)
    }

    @Test("A key expires after the idle window")
    func expiresAfterWindow() async throws {
        let policy = TTIPolicy(tti: 0.05)
        policy.itemInserted(forKey: "k")

        try await Task.sleep(nanoseconds: 150_000_000)

        #expect(policy.isItemExpired(forKey: "k", entryDate: Date()))
    }

    @Test("removeAll forgets every key")
    func removeAll() {
        let policy = TTIPolicy(tti: 100)
        policy.itemInserted(forKey: "a")
        policy.removeAll()
        #expect(policy.isItemExpired(forKey: "a", entryDate: Date()))
    }
}
