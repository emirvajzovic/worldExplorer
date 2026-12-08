import StyleGuide
import SwiftUI

/// The letters at the edge of the list. Touching a letter, or sliding a finger
/// along them, brings that letter's section to the top.
///
/// It is hidden from VoiceOver, which moves between the section headings.
struct SectionIndexView: View {
    let titles: [String]
    let onSelect: (String) -> Void

    @State private var selected: String?

    var body: some View {
        VStack(spacing: Spacing.spacing2) {
            ForEach(titles, id: \.self) { title in
                StyleLabel(title, typography: .captionEmphasized, color: .accent)
            }
        }
        .padding(.horizontal, Spacing.spacing6)
        .padding(.vertical, Spacing.spacing4)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .overlay {
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: .zero)
                            .onChanged { value in
                                select(at: value.location.y, height: geometry.size.height)
                            }
                            .onEnded { _ in
                                selected = nil
                            }
                    )
            }
        }
        .accessibilityHidden(true)
    }

    /// The letter under the finger, told to the list once per letter.
    private func select(at offset: CGFloat, height: CGFloat) {
        guard let title = Self.title(at: offset, height: height, in: titles), title != selected else { return }
        selected = title
        onSelect(title)
    }

    /// The titles share the height equally; a finger above the first or below
    /// the last still means the first or the last.
    nonisolated static func title(at offset: CGFloat, height: CGFloat, in titles: [String]) -> String? {
        guard height > .zero, let last = titles.indices.last else { return nil }
        let position = Int((offset / height * CGFloat(titles.count)).rounded(.down))
        return titles[min(max(position, titles.startIndex), last)]
    }
}
