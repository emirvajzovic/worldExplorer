#if canImport(UIKit)
    import UIKit

    /// In-memory ``Storage`` specialized for decoded `UIImage` bitmaps, backed by
    /// `NSCache`.
    ///
    /// Unlike ``MemoryStorage`` (a plain dictionary with no bounds), `ImageStorage`
    /// is sized for images: it caps total memory at a fixed cost limit and lets the
    /// system evict entries automatically under memory pressure — the behaviour a
    /// decoded-image cache needs so large bitmaps never grow unbounded or get the
    /// app jettisoned. Bounding memory here is a *storage/capacity* concern,
    /// deliberately separate from time-based expiration (that's a ``CachePolicy``).
    ///
    /// Each image's cost is measured from its decoded bitmap
    /// (`bytesPerRow * height`), the true in-memory footprint — more accurate than
    /// the source (compressed) byte count.
    ///
    /// Only `UIImage` values are retained; inserting any other type is a no-op.
    /// Not thread-safe on its own — use it through a ``Cache`` (e.g.
    /// ``StandardCache``), which serializes access.
    public final class ImageStorage: Storage {
        private let storage = NSCache<NSString, UIImage>()

        /// Best-effort view of the keys currently held. Kept in sync on explicit
        /// insert/remove; automatic `NSCache` evictions (count/cost limit or memory
        /// pressure) are *not* reflected here, so ``isEmpty()`` may still report
        /// `false` after the system has silently purged entries. Adequate for a
        /// cache, where `isEmpty` is informational and a miss is cheap.
        private var keys: Set<String> = []

        /// - Parameters:
        ///   - countLimit: maximum number of images to retain (`0` = unlimited).
        ///   - totalCostLimit: maximum total decoded-bitmap cost, in bytes, to
        ///     retain before the least-recently-used entries are evicted. Defaults
        ///     to 100 MB.
        public init(countLimit: Int = 300, totalCostLimit: Int = 100 * 1024 * 1024) {
            storage.countLimit = countLimit
            storage.totalCostLimit = totalCostLimit
        }

        public func insert(_ value: Any, forKey key: String) {
            guard let image = value as? UIImage else { return }
            storage.setObject(image, forKey: key as NSString, cost: Self.cost(of: image))
            keys.insert(key)
        }

        public func value(forKey key: String) -> Any? {
            storage.object(forKey: key as NSString)
        }

        public func removeValue(forKey key: String) {
            storage.removeObject(forKey: key as NSString)
            keys.remove(key)
        }

        public func removeAll() {
            storage.removeAllObjects()
            keys.removeAll()
        }

        public func isEmpty() -> Bool {
            keys.isEmpty
        }

        /// Decoded-bitmap footprint in bytes: `bytesPerRow * height` when a backing
        /// `CGImage` is available, falling back to `width * height * scale² * 4`.
        private static func cost(of image: UIImage) -> Int {
            if let cgImage = image.cgImage {
                return cgImage.bytesPerRow * cgImage.height
            }
            let scale = image.scale
            return Int(image.size.width * scale * image.size.height * scale * 4)
        }
    }
#endif
