import Cache
import Foundation
import Testing

@Suite("FileStorage")
struct FileStorageTests {
    /// A fresh temporary directory name, unique per test, cleaned up on deinit.
    private final class TempDir {
        let name = "cache-tests-\(UUID().uuidString)"
        var url: URL {
            URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(name)
        }

        deinit { try? FileManager.default.removeItem(at: url) }
    }

    private func makeStorage(_ dir: TempDir) -> FileStorage {
        FileStorage(directory: dir.name, storageDirectory: .temporary)
    }

    @Test("Round-trips NSCoding-bridged values")
    func roundTrip() {
        let dir = TempDir()
        let storage = makeStorage(dir)

        storage.insert("hello", forKey: "greeting")
        storage.insert(7, forKey: "count")
        storage.insert(["a", "b"], forKey: "list")

        #expect(storage.value(forKey: "greeting") as? String == "hello")
        #expect(storage.value(forKey: "count") as? Int == 7)
        #expect(storage.value(forKey: "list") as? [String] == ["a", "b"])
    }

    @Test("Values persist across storage instances at the same path")
    func persistsAcrossInstances() {
        let dir = TempDir()
        makeStorage(dir).insert("kept", forKey: "k")

        let reopened = makeStorage(dir)
        #expect(reopened.value(forKey: "k") as? String == "kept")
    }

    @Test("Missing keys return nil")
    func missingKey() {
        let dir = TempDir()
        #expect(makeStorage(dir).value(forKey: "absent") == nil)
    }

    @Test("Keys with path-unfriendly characters are handled")
    func awkwardKey() {
        let dir = TempDir()
        let storage = makeStorage(dir)
        let key = "user/profile:42 cache"

        storage.insert("ok", forKey: key)
        #expect(storage.value(forKey: key) as? String == "ok")
    }

    @Test("removeValue deletes one file")
    func removeValue() {
        let dir = TempDir()
        let storage = makeStorage(dir)
        storage.insert("a", forKey: "a")
        storage.insert("b", forKey: "b")

        storage.removeValue(forKey: "a")

        #expect(storage.value(forKey: "a") == nil)
        #expect(storage.value(forKey: "b") as? String == "b")
    }

    @Test("removeAll clears the directory")
    func removeAll() {
        let dir = TempDir()
        let storage = makeStorage(dir)
        storage.insert("a", forKey: "a")
        storage.insert("b", forKey: "b")

        storage.removeAll()

        #expect(storage.isEmpty())
        #expect(storage.value(forKey: "a") == nil)
    }

    @Test("isEmpty reflects contents")
    func isEmpty() {
        let dir = TempDir()
        let storage = makeStorage(dir)
        #expect(storage.isEmpty())

        storage.insert("x", forKey: "k")
        #expect(storage.isEmpty() == false)
    }
}
