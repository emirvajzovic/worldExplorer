import MVVM
import Observation
import StyleGuide
import SwiftUI

/// The feature's first screen: every country in alphabetical order, with the
/// states around it — loading, empty, failed, and saved-but-not-refreshed.
struct CountryListView<VM: ViewModel>: View
where VM.State == CountryListViewState, VM.Event == CountryListViewEvent {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    /// The text of the search field. The view model hears of every change.
    @State private var query = ""
    /// The search field is in use: the index at the edge makes way for it.
    @State private var isSearching = false
    /// The height of the screen between the bars, and of the filters and the
    /// banner: what is left is the room of a state that is not a list.
    @State private var pageHeight: CGFloat = .zero
    @State private var headerHeight: CGFloat = .zero
    
    private let viewModel: VM
    
    init(viewModel: VM) {
        self.viewModel = viewModel
    }
    
    var body: some View {
        list
            .background(Palette.background.color)
            .navigationTitle(viewModel.state.screenTitle)
            .refreshable { await refresh() }
            .searchable(text: $query, isPresented: $isSearching, prompt: viewModel.state.searchPrompt)
            .autocorrectionDisabled()
            .onChange(of: query) { _, text in viewModel.trigger(.searchQueryChanged(text)) }
            .onAppear { viewModel.trigger(.onAppear) }
    }
    
    /// One list for everything the state has to show: the filters and the
    /// banner first, then the countries or what stands in for them.
    ///
    /// It is the same list in every state on purpose. The navigation bar follows
    /// the screen's scroll view, and a state that brought a scroll view of its
    /// own made the large title drop out for a moment on the way back.
    private var list: some View {
        let content = viewModel.state.content
        // The index is a shortcut for the eye and the thumb. At the accessibility
        // text sizes its letters would not fit the height of the screen, and
        // VoiceOver moves between the headings instead.
        let index = dynamicTypeSize.isAccessibilitySize ? [] : Self.indexTitles(of: content)
        let trailing = index.isEmpty ? Metrics.edge : Metrics.indexInset
        
        return ScrollViewReader { proxy in
            List {
                header
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
                // A row centers what it holds. While the row is not yet as
                // tall as the header, the filters stay where they are.
                    .frame(maxHeight: .infinity, alignment: .top)
                    .listRowInsets(Self.rowInsets(bottom: Metrics.belowHeader, trailing: trailing))
                    .plainListRow()
                
                switch content {
                case let .countries(items, _):
                    countryRows(items, trailing: trailing)
                case .loading:
                    stateRow {
                        ProgressView()
                            .accessibilityLabel(viewModel.state.loadingAccessibilityLabel)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                case let .message(message):
                    stateRow { messageView(message) }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .environment(\.defaultMinListRowHeight, .zero)
            .contentMargins(.bottom, Metrics.belowContent, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.height - geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom
            } action: { pageHeight = $0 }
                .overlay(alignment: .trailing) {
                    if !index.isEmpty, !isSearching {
                        SectionIndexView(titles: index) { title in
                            proxy.scrollTo(title, anchor: .top)
                        }
                    }
                }
        }
    }
    
    /// The letters the index at the edge of the list shows.
    private static func indexTitles(of content: CountryListViewState.Content) -> [String] {
        guard case let .countries(_, indexTitles) = content else { return [] }
        return indexTitles
    }
    
    /// Asks for a refresh and stays until the state says it is over, so the
    /// list keeps its spinner for as long as the refresh takes.
    private func refresh() async {
        viewModel.trigger(.refresh)
        
        while viewModel.state.isRefreshing {
            await withCheckedContinuation { continuation in
                withObservationTracking {
                    _ = viewModel.state.isRefreshing
                } onChange: {
                    continuation.resume()
                }
            }
        }
    }
    
    // MARK: - Countries
    
    /// Each letter's heading and the card of its countries, as rows of the list.
    private func countryRows(_ items: [CountryListViewState.Item], trailing: CGFloat) -> some View {
        ForEach(items) { item in
            switch item {
            case let .header(title):
                StyleSectionHeader(title)
                    .padding(.leading, Spacing.spacing4)
                    .listRowInsets(Self.rowInsets(bottom: Metrics.belowHeading, trailing: trailing))
                    .plainListRow()
            case let .country(row, position):
                StyleListRow(
                    leading: row.flagEmoji,
                    title: row.name,
                    subtitle: row.region,
                    accessory: row.isFavorite ? favoriteMark : nil
                ) {
                    viewModel.trigger(.countrySelected(code: row.code))
                }
                .accessibilityIdentifier(Self.rowIdentifier(for: row.code))
                .cardRow(position)
                .listRowInsets(Self.rowInsets(bottom: position.isLast ? Metrics.belowCard : .zero, trailing: trailing))
                .plainListRow()
            }
        }
    }
    
    /// The star of a favorite country.
    private var favoriteMark: StyleListRowAccessory {
        StyleListRowAccessory(
            icon: .starFilled,
            color: .favorite,
            accessibilityLabel: viewModel.state.favoriteAccessibilityLabel
        )
    }
    
    static func rowIdentifier(for code: String) -> String {
        "country-row-\(code)"
    }
    
    // MARK: - Other states
    
    /// What is shown instead of countries: one row that fills what the filters
    /// and the banner leave of the screen, and grows when it is taller.
    private func stateRow(@ViewBuilder _ body: () -> some View) -> some View {
        // The gaps the list puts around the row are not the row's to fill.
        let gaps = Metrics.belowHeader + Metrics.belowState + Metrics.belowContent
        let height = max(.zero, pageHeight - headerHeight - gaps)
        
        return body()
            .frame(maxWidth: .infinity, minHeight: height, alignment: .top)
            .listRowInsets(Self.rowInsets(bottom: Metrics.belowState, trailing: Metrics.edge))
            .plainListRow()
    }
    
    /// A message's one action is always to try again.
    private func messageView(_ message: CountryListViewState.Message) -> some View {
        StyleStateView(
            icon: message.icon,
            title: message.title,
            message: message.text,
            detail: message.detail,
            action: message.actionTitle.map { title in
                StyleStateAction(title) { viewModel.trigger(.retry) }
            }
        )
    }
    
    // MARK: - Header
    
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing16) {
            filters
            banner
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    /// The chips and, at the end of their row, the sign that a search is
    /// still being answered.
    private var filters: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.spacing8))
        : AnyLayout(HStackLayout(spacing: Spacing.spacing8))
        
        return HStack(spacing: Spacing.spacing8) {
            layout {
                ForEach(viewModel.state.filters) { option in
                    StyleFilterChip(option.title, icon: option.icon, isSelected: option.isSelected) {
                        viewModel.trigger(.filterSelected(id: option.id))
                    }
                }
            }
            Spacer(minLength: .zero)
            searchIndicator
        }
    }
    
    /// A small spinner while the server is asked for the text in the search
    /// field. Its room is kept when it is not shown, so the chips beside it
    /// never move.
    private var searchIndicator: some View {
        ProgressView()
            .controlSize(.small)
            .hidden()
            .overlay {
                if viewModel.state.showsSearchIndicator {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel(viewModel.state.searchingAccessibilityLabel)
                }
            }
    }
    
    @ViewBuilder
    private var banner: some View {
        if let banner = viewModel.state.banner {
            StyleBanner(type: .warning, icon: banner.icon, title: banner.title, message: banner.message)
        }
    }
    
    // MARK: - Metrics
    
    /// The space around a row of the list. The gap to the next row is the
    /// row's own bottom inset: a list has no spacing between its rows.
    private static func rowInsets(bottom: CGFloat, trailing: CGFloat) -> EdgeInsets {
        EdgeInsets(top: .zero, leading: Metrics.edge, bottom: bottom, trailing: trailing)
    }
}

/// The distances of the list. Each gap has one name, so the row that leaves a
/// gap and the row that works out the room left over cannot disagree.
private enum Metrics {
    /// From the edge of the screen to a row.
    static let edge = Spacing.spacing20
    /// Room at the trailing edge for the index.
    static let indexInset = Spacing.spacing24 + Spacing.spacing4
    /// Under the filters and the banner.
    static let belowHeader = Spacing.spacing16
    /// Under a letter's heading.
    static let belowHeading = Spacing.spacing8
    /// Under the card of a letter.
    static let belowCard = Spacing.spacing16
    /// Under a state that is not a list.
    static let belowState = Spacing.spacing24
    /// Under everything the list scrolls.
    static let belowContent = Spacing.spacing8
}

// MARK: - Previews

#if DEBUG
private typealias PreviewModel = PreviewViewModel<
    CountryListViewState, CountryListViewEvent, CountryListViewModelEvent
>

@MainActor
private func listPreview(_ state: CountryListViewState) -> some View {
    NavigationStack {
        CountryListView<PreviewModel>(viewModel: PreviewModel(state: state))
    }
}

#Preview("List") {
    listPreview(.previewList)
}

#Preview("List — favorites") {
    listPreview(.previewFavorites)
}

#Preview("List — dark, largest text size") {
    listPreview(.previewList)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Search results") {
    listPreview(.previewSearchResults)
}

#Preview("Search — the server is still asked") {
    listPreview(.previewSearchPending)
}

#Preview("Search — no matches") {
    listPreview(.previewNoMatches)
}

#Preview("Loading") {
    listPreview(.previewLoading)
}

#Preview("Empty") {
    listPreview(.previewEmpty)
}

#Preview("No favorites") {
    listPreview(.previewNoFavorites)
}

#Preview("Failed — offline") {
    listPreview(.previewFailedOffline)
}

#Preview("Failed — server") {
    listPreview(.previewFailedServer)
}

#Preview("Offline, saved list") {
    listPreview(.previewOfflineSaved)
}

#Preview("Incomplete list") {
    listPreview(.previewIncomplete)
}
#endif
