import RemoteImage
import StyleGuide
import SwiftUI

/// A country's flag: the picture from the flag service, and the flag's emoji
/// while the picture loads, when it cannot be had, or when there is none.
/// A picture that could not be had is asked for again when `retry` changes;
/// one on screen stays.
struct FlagView: View {
    let flag: CountryDetailViewState.Flag
    let size: StyleFlagSize
    let retry: Int

    /// `RemoteImage` loads again only as a new view: a new value makes one.
    @State private var attempt = 0
    /// The picture could not be had.
    @State private var hasFailed = false

    var body: some View {
        StyleFlag(size: size) {
            RemoteImage(url: flag.imageURL, contentMode: .fill) {
                emoji
            } failure: {
                emoji.onAppear { hasFailed = true }
            }
            .id(attempt)
        }
        .onChange(of: retry) {
            guard hasFailed else { return }
            hasFailed = false
            attempt += 1
        }
    }

    private var emoji: some View {
        StyleLabel(flag.emoji, typography: size.emoji)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.chip.color)
    }
}
