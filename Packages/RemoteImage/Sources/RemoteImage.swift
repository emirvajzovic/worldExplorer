import SwiftUI

/// A caching, background-decoding, downsampling drop-in replacement for
/// SwiftUI's `AsyncImage`.
///
/// `AsyncImage` decodes the full-resolution source image on the main thread
/// and never caches the decoded bitmap, which is the root cause of scroll
/// jank on screens with many remote images (galleries, feed logos, avatars,
/// cover photos). `RemoteImage` instead:
///
/// - **measures its own layout size** (`GeometryReader`) and asks ImageIO to
///   decode straight to that *display* pixel size (`ImageDownsampler`),
///   never the source resolution — the biggest win for ~4000px sources shown
///   in small tiles/avatars;
/// - **downloads and decodes off the main thread**, only publishing the
///   finished `UIImage` back on the main actor;
/// - **caches decoded bitmaps** in a shared `RemoteImageCache` keyed by
///   `(url, pixel size)`, on top of a shared `URLCache`-backed `URLSession`
///   (`RemoteImageLoader`) for the HTTP layer — a tile scrolled off-screen
///   and back is served instantly, with no re-download and no re-decode.
///
/// It fills and clips to whatever frame the caller imposes and never
/// reflows; constrain its size exactly as you did around `AsyncImage`
/// (`.frame`, `.aspectRatio`, `.clipShape`, …).
///
/// ```swift
/// RemoteImage(url: url, contentMode: .fill) {
///     placeholderView // shown while loading, on failure, and for a nil url
/// }
/// .frame(width: 40, height: 40)
/// .clipShape(Circle())
/// ```
///
/// Supply a distinct failure view when it should differ from the
/// placeholder:
///
/// ```swift
/// RemoteImage(
///     url: url,
///     contentMode: .fill,
///     placeholder: { Color.secondary.opacity(0.2) },
///     failure: { Image(systemName: "photo") }
/// )
/// ```
///
/// For tests/previews, inject a synchronous `RemoteImageLoading` stand-in
/// via `imageLoader:` instead of hitting the network.
public struct RemoteImage<Placeholder: View, Failure: View>: View {
    private let url: URL?
    private let contentMode: ContentMode
    private let accessibilityLabel: String?
    private let imageLoader: RemoteImageLoading
    private let placeholder: Placeholder
    private let failure: Failure

    @Environment(\.displayScale) private var displayScale
    @State private var phase: Phase = .empty

    /// - Parameters:
    ///   - url: the remote image location. `nil` renders the placeholder and
    ///     never attempts a load.
    ///   - contentMode: `.fill` (default) or `.fit`, applied the same way
    ///     `Image.resizable().aspectRatio(contentMode:)` would be.
    ///   - accessibilityLabel: when `nil` (default) the image is treated as
    ///     decorative and hidden from VoiceOver — the common case for
    ///     avatars/gallery tiles/cover photos that sit next to their own
    ///     accessible text. Pass a label for images that carry information on
    ///     their own.
    ///   - imageLoader: defaults to the shared, network-backed loader;
    ///     override in tests/previews with a synchronous stand-in.
    ///   - placeholder: shown while loading, on failure, and for a `nil` url.
    ///   - failure: shown only once loading fails; defaults to `placeholder`
    ///     via the same-type initializer below.
    public init(
        url: URL?,
        contentMode: ContentMode = .fill,
        accessibilityLabel: String? = nil,
        imageLoader: RemoteImageLoading = RemoteImageLoader.shared,
        @ViewBuilder placeholder: () -> Placeholder,
        @ViewBuilder failure: () -> Failure
    ) {
        self.url = url
        self.contentMode = contentMode
        self.accessibilityLabel = accessibilityLabel
        self.imageLoader = imageLoader
        self.placeholder = placeholder()
        self.failure = failure()
    }

    public var body: some View {
        GeometryReader { proxy in
            stateView
                .frame(width: proxy.size.width, height: proxy.size.height)
                .task(id: LoadKey(url: url, size: proxy.size, scale: displayScale)) {
                    await load(pointSize: proxy.size)
                }
        }
        .clipped()
        .accessibilityHidden(accessibilityLabel == nil)
        .accessibilityLabel(accessibilityLabel.map { Text($0) } ?? Text(""))
    }

    @ViewBuilder
    private var stateView: some View {
        switch phase {
        case .empty:
            placeholder
        case let .loaded(image):
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
                // A cheap opacity crossfade on an already-decoded bitmap —
                // avoids both the jarring pop-in of no transition and the
                // hitch a heavier transition would cause while scrolling.
                .transition(.opacity)
        case .failed:
            failure
        }
    }

    @MainActor
    private func load(pointSize: CGSize) async {
        guard let url, pointSize.width > 0, pointSize.height > 0 else {
            phase = .empty
            return
        }

        // Reset before loading: this task only (re)runs when the url or the
        // measured size actually changed (see `LoadKey`), so a reused view
        // (e.g. a recycled list row) must not keep showing the previous
        // row's image while the new one loads.
        phase = .empty

        let pixelSize = CGSize(width: pointSize.width * displayScale, height: pointSize.height * displayScale)
        do {
            let image = try await imageLoader.image(for: url, targetPixelSize: pixelSize)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: RemoteImageAnimation.crossfadeDuration)) {
                phase = .loaded(image)
            }
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failed
        }
    }

    private enum Phase {
        case empty
        case loaded(UIImage)
        case failed
    }

    /// Identifies one loading attempt. Re-derived every layout pass but only
    /// actually changes — and therefore only restarts the `.task` — when the
    /// url, the *rounded* measured size, or the screen scale changes.
    private struct LoadKey: Equatable {
        let url: URL?
        let width: Int
        let height: Int
        let scale: Int

        init(url: URL?, size: CGSize, scale: CGFloat) {
            self.url = url
            width = Int(size.width.rounded())
            height = Int(size.height.rounded())
            self.scale = Int((scale * 100).rounded())
        }
    }
}

// MARK: - Convenience init (same view for placeholder + failure)

public extension RemoteImage where Failure == Placeholder {
    init(
        url: URL?,
        contentMode: ContentMode = .fill,
        accessibilityLabel: String? = nil,
        imageLoader: RemoteImageLoading = RemoteImageLoader.shared,
        @ViewBuilder placeholder: () -> Placeholder
    ) {
        self.init(
            url: url,
            contentMode: contentMode,
            accessibilityLabel: accessibilityLabel,
            imageLoader: imageLoader,
            placeholder: placeholder,
            failure: placeholder
        )
    }
}

enum RemoteImageAnimation {
    static let crossfadeDuration: TimeInterval = 0.12
}

// MARK: - Previews

#if DEBUG
    #Preview("RemoteImage — placeholder — light") {
        RemoteImagePreviewMatrix(url: nil)
            .preferredColorScheme(.light)
    }

    #Preview("RemoteImage — placeholder — dark") {
        RemoteImagePreviewMatrix(url: nil)
            .preferredColorScheme(.dark)
    }

    #Preview("RemoteImage — loading — light") {
        RemoteImagePreviewMatrix(url: URL(string: "https://flags.restcountries.com/v5/w640/ca.png"))
            .preferredColorScheme(.light)
    }

    #Preview("RemoteImage — loading — dark — dynamic type XXL") {
        RemoteImagePreviewMatrix(url: URL(string: "https://flags.restcountries.com/v5/w640/ca.png"))
            .preferredColorScheme(.dark)
            .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
    }

    private struct RemoteImagePreviewMatrix: View {
        let url: URL?

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                Text("Avatar (circular, fill)")
                    .font(.footnote)
                RemoteImage(url: url, contentMode: .fill) {
                    ZStack {
                        Color.secondary.opacity(0.15)
                        Image(systemName: "building.2")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 64, height: 64)
                .clipShape(Circle())

                Text("Gallery tile (fixed aspect ratio, fill)")
                    .font(.footnote)
                RemoteImage(url: url, contentMode: .fill) {
                    Color.secondary.opacity(0.15)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(1200 / 800, contentMode: .fill)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                Text("Cover photo (fixed height, fill)")
                    .font(.footnote)
                RemoteImage(url: url, contentMode: .fill) {
                    Color.secondary.opacity(0.15)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 120)
            }
            .padding(16)
        }
    }
#endif
