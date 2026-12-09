import RemoteImage
import Testing
import UIKit

struct ImageDownsamplerTests {
    @Test("Downsampling a large source never returns a bitmap bigger than the requested pixel size")
    func whenSourceIsLargerThanTarget_shouldNotExceedTargetPixelSize() throws {
        let sourceData = try Self.pngData(pixelSize: CGSize(width: 4000, height: 4000))

        let result = ImageDownsampler.downsample(data: sourceData, toPixelSize: CGSize(width: 40, height: 40))

        let image = try Self.unwrap(result)
        let maxRequested: CGFloat = 40
        #expect(image.size.width * image.scale <= maxRequested + 1)
        #expect(image.size.height * image.scale <= maxRequested + 1)
    }

    @Test("Downsampling preserves the source aspect ratio")
    func whenSourceIsWide_shouldPreserveAspectRatio() throws {
        let sourceData = try Self.pngData(pixelSize: CGSize(width: 1200, height: 800))

        let result = ImageDownsampler.downsample(data: sourceData, toPixelSize: CGSize(width: 300, height: 300))

        let image = try Self.unwrap(result)
        let aspectRatio = (image.size.width * image.scale) / (image.size.height * image.scale)
        #expect(abs(aspectRatio - 1200.0 / 800.0) < 0.05)
    }

    @Test("Undecodable data returns nil instead of crashing")
    func whenDataIsNotAnImage_shouldReturnNil() {
        let garbage = Data([0x00, 0x01, 0x02, 0x03])

        let result = ImageDownsampler.downsample(data: garbage, toPixelSize: CGSize(width: 40, height: 40))

        #expect(result == nil)
    }

    @Test("A zero-sized target returns nil instead of asking ImageIO for a degenerate thumbnail")
    func whenTargetSizeIsZero_shouldReturnNil() throws {
        let sourceData = try Self.pngData(pixelSize: CGSize(width: 100, height: 100))

        let result = ImageDownsampler.downsample(data: sourceData, toPixelSize: .zero)

        #expect(result == nil)
    }

    // MARK: - Helpers

    private static func pngData(pixelSize: CGSize) throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: pixelSize, format: {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            return format
        }())
        let image = renderer.image { context in
            UIColor.systemRed.setFill()
            context.fill(CGRect(origin: .zero, size: pixelSize))
        }
        return try unwrap(image.pngData())
    }

    private static func unwrap<T>(_ value: T?, _ message: String = "Expected a non-nil value") throws -> T {
        guard let value else {
            throw TestFailure(message: message)
        }
        return value
    }

    private struct TestFailure: Error {
        let message: String
    }
}
