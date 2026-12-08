import RemoteImage
import StyleGuide
import SwiftUI

/// A country's flag: the picture from the flag service, and the flag's emoji
/// while the picture loads, when it cannot be had, or when there is none.
struct FlagView: View {
    let flag: CountryDetailViewState.Flag
    let size: StyleFlagSize

    var body: some View {
        StyleFlag(size: size) {
            RemoteImage(url: flag.imageURL, contentMode: .fill) {
                StyleLabel(flag.emoji, typography: size.emoji)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.chip.color)
            }
        }
    }
}
