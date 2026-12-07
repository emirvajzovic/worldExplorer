import ImageIO
import UIKit

/// Decodes raw image bytes directly to a target *display* pixel size using
/// ImageIO thumbnailing, instead of decoding the full-resolution source and
/// resizing it afterwards.
///
/// This is the core fix for the scroll jank `RemoteImage` replaces
/// `AsyncImage` for: a ~4000px source shown in a 40pt avatar is decoded once,
/// straight to avatar size, never at source resolution.
public enum ImageDownsampler {
    /// Downsamples `data` to a bitmap whose longer side is at most
    /// `pixelSize`'s longer side.
    ///
    /// - Parameters:
    ///   - data: raw encoded image bytes (as downloaded).
    ///   - pixelSize: the target size **in device pixels** — already
    ///     multiplied by the screen scale by the caller. The longer side of
    ///     this becomes ImageIO's `kCGImageSourceThumbnailMaxPixelSize`.
    /// - Returns: the decoded, downsampled image, or `nil` if `data` isn't a
    ///   decodable image.
    public static func downsample(data: Data, toPixelSize pixelSize: CGSize) -> UIImage? {
        guard pixelSize.width > 0, pixelSize.height > 0 else { return nil }

        let sourceOptions: [CFString: Any] = [
            kCGImageSourceShouldCache: false,
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }

        let maxPixelSize = max(pixelSize.width, pixelSize.height)
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}
