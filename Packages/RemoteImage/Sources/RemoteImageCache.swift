import Cache
import UIKit

/// Shared, process-wide cache of **decoded** images keyed by `(url, target
/// pixel size)`.
///
/// This sits on top of the HTTP-level `URLCache` (see
/// `URLSession.remoteImageSession`): the `URLCache` avoids re-downloading
/// bytes, this cache avoids re-decoding/re-downsampling them. Together they
/// guarantee a tile scrolled off-screen and back is served instantly.
///
/// Backed by the `Cache` lib's `StandardCache` over `ImageStorage` — an
/// `NSCache`-backed storage that bounds memory (100 MB of decoded-bitmap cost)
/// and evicts under memory pressure on its own. The cache is `async` because
/// `StandardCache` serializes access behind an actor; the loader is already
/// `async`, so this adds no new suspension surface to callers.
public final class RemoteImageCache: Sendable {
    /// Shared instance used by `RemoteImageLoader` by default.
    public static let shared = RemoteImageCache()

    private let cache: any Cache

    /// - Parameter cache: the backing store. Defaults to a `StandardCache`
    ///   over `ImageStorage` (100 MB decoded-bitmap budget, count-limited,
    ///   memory-pressure eviction). Inject a stand-in in tests.
    public init(cache: any Cache = StandardCache(storage: ImageStorage())) {
        self.cache = cache
    }

    public func image(forKey key: String) async -> UIImage? {
        await cache.value(forKey: key)
    }

    public func setImage(_ image: UIImage, forKey key: String) async {
        await cache.insert(image, forKey: key)
    }

    public func removeAll() async {
        await cache.removeAll()
    }

    /// Cache key combining the URL and the **rounded** target pixel size —
    /// sub-pixel jitter between layout passes must not cause a cache miss.
    public static func key(for url: URL, pixelSize: CGSize) -> String {
        "\(url.absoluteString)#\(Int(pixelSize.width.rounded()))x\(Int(pixelSize.height.rounded()))"
    }
}
