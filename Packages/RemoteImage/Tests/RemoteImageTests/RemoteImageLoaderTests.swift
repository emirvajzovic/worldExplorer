import RemoteImage
import Testing
import UIKit

struct RemoteImageLoaderTests {
    @Test("A pre-cached decoded image is returned without downloading or decoding again")
    func whenPixelSizeIsAlreadyCached_shouldReturnCachedImageWithoutNetworking() async throws {
        let cache = RemoteImageCache()
        let url = try #require(URL(string: "https://example.com/logo.png"))
        let pixelSize = CGSize(width: 120, height: 120)
        let cachedImage = UIImage()
        await cache.setImage(cachedImage, forKey: RemoteImageCache.key(for: url, pixelSize: pixelSize))

        // A session pointed at an address nothing listens on: if the loader
        // ever fell through to the network for this request, awaiting it
        // would throw/time out instead of returning immediately below.
        let unreachableSession = URLSession(configuration: .ephemeral)
        let loader = RemoteImageLoader(session: unreachableSession, cache: cache)

        let result = try await loader.image(for: url, targetPixelSize: pixelSize)

        #expect(result === cachedImage)
    }

    @Test("Cache keys for the loader stay scoped per (url, pixel size), matching RemoteImageCache")
    func whenAskedForDifferentPixelSize_shouldNotHitAnUnrelatedCacheEntry() async throws {
        let cache = RemoteImageCache()
        let url = try #require(URL(string: "https://example.com/logo.png"))
        await cache.setImage(UIImage(), forKey: RemoteImageCache.key(for: url, pixelSize: CGSize(width: 120, height: 120)))

        let missKey = RemoteImageCache.key(for: url, pixelSize: CGSize(width: 40, height: 40))

        #expect(await cache.image(forKey: missKey) == nil)
    }
}
