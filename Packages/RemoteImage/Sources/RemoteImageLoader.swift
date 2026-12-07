import Foundation
import UIKit

/// Errors surfaced by `RemoteImageLoading` conformers.
public enum RemoteImageError: Error, Sendable, Equatable {
    /// The HTTP response was not in the 2xx range.
    case invalidResponse
    /// `data` could not be decoded as an image.
    case decodingFailed
}

/// Abstraction over "fetch + downsample a remote image for a given pixel
/// size" that `RemoteImage` is driven by.
///
/// Production code uses `RemoteImageLoader.shared`. Tests / previews can
/// inject a synchronous, deterministic stand-in that returns a local
/// `UIImage` instead of hitting the network.
public protocol RemoteImageLoading: Sendable {
    /// - Parameters:
    ///   - url: the remote image location.
    ///   - targetPixelSize: the size the image will be displayed at, **in
    ///     device pixels** (i.e. already multiplied by the screen scale).
    ///     Conforming types must never hand back a bitmap larger than this.
    func image(for url: URL, targetPixelSize: CGSize) async throws -> UIImage
}

/// Default `RemoteImageLoading`: downloads through a shared,
/// `URLCache`-backed `URLSession` (HTTP-level caching), downsamples off the
/// main thread with ImageIO (`ImageDownsampler`), and stores the decoded
/// bitmap in a shared `RemoteImageCache` keyed by `(url, pixel size)` — a tile
/// that scrolls off-screen and back is served instantly, with no re-download
/// and no re-decode.
///
/// Nothing here ever touches the main thread except the final, already-
/// decoded `UIImage` handed back to the `await` call site.
public final class RemoteImageLoader: RemoteImageLoading, @unchecked Sendable {
    /// Shared instance used by `RemoteImage` by default.
    public static let shared = RemoteImageLoader()

    private let session: URLSession
    private let cache: RemoteImageCache

    public init(
        session: URLSession = .remoteImageSession,
        cache: RemoteImageCache = .shared
    ) {
        self.session = session
        self.cache = cache
    }

    public func image(for url: URL, targetPixelSize: CGSize) async throws -> UIImage {
        let key = RemoteImageCache.key(for: url, pixelSize: targetPixelSize)
        if let cached = await cache.image(forKey: key) {
            return cached
        }

        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200 ..< 300).contains(http.statusCode) {
            throw RemoteImageError.invalidResponse
        }

        guard let image = ImageDownsampler.downsample(data: data, toPixelSize: targetPixelSize) else {
            throw RemoteImageError.decodingFailed
        }

        await cache.setImage(image, forKey: key)
        return image
    }
}

public extension URLSession {
    /// Shared session for `RemoteImage`, configured with a dedicated
    /// `URLCache` (memory + disk) so the HTTP layer caches raw responses on
    /// top of the decoded-bitmap `RemoteImageCache`.
    static let remoteImageSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 20 * 1024 * 1024,
            diskCapacity: 150 * 1024 * 1024,
            diskPath: "RemoteImageCache"
        )
        configuration.requestCachePolicy = .useProtocolCachePolicy
        return URLSession(configuration: configuration)
    }()
}
