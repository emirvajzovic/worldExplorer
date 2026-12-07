import Foundation
import OSLog

/// Which system directory a ``FileStorage`` writes into.
public enum FileStorageDirectory {
    case cache // Library/Caches
    case document // Documents (backed up by iCloud)
    case temporary // tmp (auto-cleaned by OS)
}

/// Disk-backed ``Storage`` that persists each value as a file.
///
/// Values are serialized with `NSKeyedArchiver` (for `NSCoding` types) or
/// `JSONEncoder` (for `Codable` types) and written atomically. Keys are
/// percent-encoded to form file-system-safe names. Not thread-safe on its own —
/// use it through a ``Cache``, which serializes access.
public final class FileStorage: Storage {
    private let fileManager: FileManager
    private let cacheDirectory: URL
    private let logger: Logger

    public init(
        directory: String = "com.cache.filestorage",
        storageDirectory: FileStorageDirectory = .cache,
        fileManager: FileManager = .default,
        logger: Logger = Logger(subsystem: "com.cache", category: "FileStorage")
    ) {
        self.fileManager = fileManager
        self.logger = logger

        // Choose base directory based on type
        let baseDir: URL
        switch storageDirectory {
        case .cache:
            baseDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        case .document:
            baseDir = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        case .temporary:
            baseDir = URL(fileURLWithPath: NSTemporaryDirectory())
        }

        cacheDirectory = baseDir.appendingPathComponent(directory, isDirectory: true)

        try? fileManager.createDirectoryIfNeeded(at: cacheDirectory)
    }

    public func insert(_ value: Any, forKey key: String) {
        let fileURL = fileURL(for: key)

        do {
            let data = try serialize(value)

            try data.write(to: fileURL, options: .atomic)

        } catch {
            #if DEBUG
                logger.error("Failed to insert value for key '\(key)': \(error.localizedDescription)")
            #endif
        }
    }

    public func value(forKey key: String) -> Any? {
        let fileURL = fileURL(for: key)

        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: fileURL)
            return try deserialize(data)
        } catch {
            #if DEBUG
                logger.error("Failed to read value for key '\(key)': \(error.localizedDescription)")
            #endif
            return nil
        }
    }

    public func removeValue(forKey key: String) {
        let fileURL = fileURL(for: key)

        do {
            try fileManager.removeItem(at: fileURL)
        } catch {
            #if DEBUG
                logger.error("Failed to remove value for key '\(key)': \(error.localizedDescription)")
            #endif
        }
    }

    public func removeAll() {
        do {
            try fileManager.removeItem(at: cacheDirectory)

            try fileManager.createDirectoryIfNeeded(at: cacheDirectory)
        } catch {
            #if DEBUG
                logger.error("Failed to remove all: \(error.localizedDescription)")
            #endif
        }
    }

    public func isEmpty() -> Bool {
        do {
            let contents = try fileManager.contentsOfDirectory(
                at: cacheDirectory,
                includingPropertiesForKeys: nil
            )
            return contents.isEmpty
        } catch {
            return true
        }
    }

    // MARK: - Private Helpers

    private func fileURL(for key: String) -> URL {
        // Sanitize key to be file-system safe
        // Allow alphanumerics, underscores, and hyphens for more readable file names
        let allowedCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-"))
        let sanitizedKey = key.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? key
        return cacheDirectory.appendingPathComponent(sanitizedKey)
    }

    /// Serialize Any value to Data using NSKeyedArchiver
    private func serialize(_ value: Any) throws -> Data {
        // Try NSKeyedArchiver for NSCoding objects
        if let codable = value as? NSCoding {
            return try NSKeyedArchiver.archivedData(
                withRootObject: codable,
                requiringSecureCoding: false
            )
        }

        // Try JSONEncoder for Codable objects
        if let encodable = value as? Encodable {
            let encoder = JSONEncoder()
            return try encoder.encode(AnyEncodable(encodable))
        }

        // Fallback: Use NSKeyedArchiver with wrapper
        return try NSKeyedArchiver.archivedData(
            withRootObject: value as AnyObject,
            requiringSecureCoding: false
        )
    }

    /// Deserialize Data back to Any value
    private func deserialize(_ data: Data) throws -> Any {
        // Mirrors `serialize`, which archives without secure coding.
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        defer { unarchiver.finishDecoding() }
        if let object = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) {
            return object
        }

        throw NSError(
            domain: "FileStorage",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "Failed to deserialize data"]
        )
    }
}

// MARK: - Codable Wrapper for Any Encodable

private struct AnyEncodable: Encodable {
    private let encode: (Encoder) throws -> Void

    init<T: Encodable>(_ wrapped: T) {
        encode = wrapped.encode
    }

    func encode(to encoder: Encoder) throws {
        try encode(encoder)
    }
}

private extension FileManager {
    /// Create directory if it doesn't exist
    func createDirectoryIfNeeded(at url: URL) throws {
        if !fileExists(atPath: url.path) {
            try createDirectory(at: url, withIntermediateDirectories: true)
        }
    }
}
