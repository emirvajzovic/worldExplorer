import RemoteImage
import Testing
import UIKit

struct RemoteImageCacheTests {
    @Test("A cache hit returns the exact same UIImage instance that was stored")
    func whenImageIsCached_shouldReturnSameInstanceOnHit() async throws {
        let cache = RemoteImageCache()
        let image = UIImage()
        let key = try RemoteImageCache.key(for: #require(URL(string: "https://example.com/logo.png")), pixelSize: CGSize(width: 40, height: 40))

        await cache.setImage(image, forKey: key)

        #expect(await cache.image(forKey: key) === image)
    }

    @Test("A miss for an unknown key returns nil")
    func whenKeyWasNeverStored_shouldReturnNilOnMiss() async {
        let cache = RemoteImageCache()

        #expect(await cache.image(forKey: "unknown-key") == nil)
    }

    @Test("The same url at different target pixel sizes produces different keys")
    func whenSameUrlDifferentSizes_shouldProduceDistinctKeys() throws {
        let url = try #require(URL(string: "https://example.com/logo.png"))

        let small = RemoteImageCache.key(for: url, pixelSize: CGSize(width: 40, height: 40))
        let large = RemoteImageCache.key(for: url, pixelSize: CGSize(width: 400, height: 400))

        #expect(small != large)
    }

    @Test("Different urls at the same target pixel size produce different keys")
    func whenDifferentUrlsSameSize_shouldProduceDistinctKeys() throws {
        let size = CGSize(width: 40, height: 40)

        let first = try RemoteImageCache.key(for: #require(URL(string: "https://example.com/a.png")), pixelSize: size)
        let second = try RemoteImageCache.key(for: #require(URL(string: "https://example.com/b.png")), pixelSize: size)

        #expect(first != second)
    }

    @Test("Sub-pixel jitter in the target size still hits the cache")
    func whenSizeHasSubPixelJitter_shouldStillHitCache() async throws {
        let cache = RemoteImageCache()
        let image = UIImage()
        let url = try #require(URL(string: "https://example.com/logo.png"))

        let key = RemoteImageCache.key(for: url, pixelSize: CGSize(width: 120.0, height: 120.0))
        await cache.setImage(image, forKey: key)

        let jitteredKey = RemoteImageCache.key(for: url, pixelSize: CGSize(width: 120.4, height: 119.6))

        #expect(await cache.image(forKey: jitteredKey) === image)
    }

    @Test("removeAll evicts previously stored images")
    func whenRemoveAllCalled_shouldEvictStoredImages() async throws {
        let cache = RemoteImageCache()
        let key = try RemoteImageCache.key(for: #require(URL(string: "https://example.com/logo.png")), pixelSize: CGSize(width: 40, height: 40))
        await cache.setImage(UIImage(), forKey: key)

        await cache.removeAll()

        #expect(await cache.image(forKey: key) == nil)
    }
}
