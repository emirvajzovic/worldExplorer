import MVVM
import StyleGuide
import SwiftUI

/// The feature's first screen: every country in alphabetical order, with the
/// states around it — loading, empty, failed, and saved-but-not-refreshed.
struct CountryListView<VM: ViewModel>: View
    where VM.State == CountryListViewState, VM.Event == CountryListViewEvent
{
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The text of the search field. The view model hears of every change.
    @State private var query = ""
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
            .searchable(text: $query, prompt: viewModel.state.searchPrompt)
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
        let index = dynamicTypeSize.isAccessibilitySize ? [] : Self.sectionTitles(of: content)
        let trailing = index.isEmpty ? Spacing.spacing20 : Self.indexInset

        return ScrollViewReader { proxy in
            List {
                header
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
                    .listRowInsets(Self.rowInsets(bottom: Spacing.spacing16, trailing: trailing))
                    .plainListRow()

                switch content {
                case let .countries(sections):
                    countryRows(sections, trailing: trailing)
                case .loading:
                    stateRow { CountryListSkeletonView() }
                case let .message(message):
                    stateRow { messageView(message) }
                case .noSearchResults:
                    stateRow {
                        ContentUnavailableView.search
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .environment(\.defaultMinListRowHeight, .zero)
            .contentMargins(.bottom, Spacing.spacing8, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.height - geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom
            } action: { pageHeight = $0 }
            .overlay(alignment: .trailing) {
                if !index.isEmpty {
                    SectionIndexView(titles: index) { title in
                        proxy.scrollTo(title, anchor: .top)
                    }
                }
            }
        }
    }

    /// The first letters of the listed countries, in order: what the index at
    /// the edge of the list shows.
    private static func sectionTitles(of content: CountryListViewState.Content) -> [String] {
        guard case let .countries(sections) = content else { return [] }
        return sections.map(\.title)
    }

    // MARK: - Countries

    /// Each letter's heading and the card of its countries, as rows of the list.
    private func countryRows(_ sections: [CountryListViewState.Section], trailing: CGFloat) -> some View {
        ForEach(CountryListItem.items(of: sections)) { item in
            switch item {
            case let .header(title):
                StyleSectionHeader(title)
                    .padding(.leading, Spacing.spacing4)
                    .listRowInsets(Self.rowInsets(bottom: Spacing.spacing8, trailing: trailing))
                    .plainListRow()
            case let .country(row, isFirst, isLast):
                CountryRowView(row: row) {
                    viewModel.trigger(.countrySelected(code: row.code))
                }
                .overlay(alignment: .bottom) {
                    if !isLast {
                        Divider()
                    }
                }
                .background(Palette.card.color, in: Self.cardShape(isFirst: isFirst, isLast: isLast))
                .listRowInsets(Self.rowInsets(bottom: isLast ? Spacing.spacing16 : .zero, trailing: trailing))
                .plainListRow()
            }
        }
    }

    // MARK: - Other states

    /// What is shown instead of countries: one row that fills what the filters
    /// and the banner leave of the screen, and grows when it is taller.
    private func stateRow(@ViewBuilder _ body: () -> some View) -> some View {
        let gaps = Spacing.spacing16 + Spacing.spacing24 + Spacing.spacing8
        let height = max(.zero, pageHeight - headerHeight - gaps)

        return body()
            .frame(maxWidth: .infinity, minHeight: height, alignment: .top)
            .listRowInsets(Self.rowInsets(bottom: Spacing.spacing24, trailing: Spacing.spacing20))
            .plainListRow()
    }

    /// A message's one action is always to try again: the search when there
    /// is text in the search field, the list otherwise.
    private func messageView(_ message: CountryListViewState.Message) -> some View {
        CountriesStateView(
            icon: message.icon,
            title: message.title,
            message: message.text,
            detail: message.detail,
            action: message.actionTitle.map { title in
                CountriesStateView.Action(title: title) { viewModel.trigger(.retry(searchText: query)) }
            }
        )
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing16) {
            filters
            if let banner = viewModel.state.banner {
                StyleBanner(type: .warning, icon: banner.icon, title: banner.title, message: banner.message)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var filters: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.spacing8))
            : AnyLayout(HStackLayout(spacing: Spacing.spacing8))

        return layout {
            ForEach(viewModel.state.filters) { option in
                StyleFilterChip(option.title, icon: option.icon, isSelected: option.isSelected) {
                    viewModel.trigger(.filterSelected(id: option.id))
                }
            }
        }
    }

    // MARK: - Metrics

    /// Room at the trailing edge for the index.
    private static var indexInset: CGFloat {
        Spacing.spacing24 + Spacing.spacing4
    }

    /// The space around a row of the list. The gap to the next row is the
    /// row's own bottom inset: a list has no spacing between its rows.
    private static func rowInsets(bottom: CGFloat, trailing: CGFloat) -> EdgeInsets {
        EdgeInsets(top: .zero, leading: Spacing.spacing20, bottom: bottom, trailing: trailing)
    }

    /// A country's share of the card of its letter: the card's corners belong
    /// to its first and its last row.
    private static func cardShape(isFirst: Bool, isLast: Bool) -> UnevenRoundedRectangle {
        let radius = CornerRadius.radius16.points ?? .zero
        let top = isFirst ? radius : .zero
        let bottom = isLast ? radius : .zero

        return UnevenRoundedRectangle(
            topLeadingRadius: top,
            bottomLeadingRadius: bottom,
            bottomTrailingRadius: bottom,
            topTrailingRadius: top,
            style: .continuous
        )
    }
}

private extension View {
    /// A row that draws itself: no separator, and the screen's background behind it.
    func plainListRow() -> some View {
        listRowSeparator(.hidden)
            .listRowBackground(Palette.background.color)
    }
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
#endif
