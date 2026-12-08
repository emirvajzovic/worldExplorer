import CountriesDomain
import MVVM
import StyleGuide
import SwiftUI

/// The feature's first screen: every country in alphabetical order, with the
/// states around it — loading, empty, failed, and saved-but-not-refreshed.
struct CountryListView<VM: ViewModel>: View
    where VM.State == CountryListViewState, VM.Event == CountryListViewEvent
{
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let viewModel: VM

    init(viewModel: VM) {
        self.viewModel = viewModel
    }

    var body: some View {
        let state = viewModel.state
        let content = state.content

        Group {
            if case let .countries(sections) = content {
                countryList(sections, state: state)
            } else {
                statePage(content, state: state)
            }
        }
        .background(Palette.background.color)
        .navigationTitle(Text(.countriesTitle))
        .searchable(text: query, prompt: Text(.searchPrompt))
        .autocorrectionDisabled()
        .onAppear { viewModel.trigger(.onAppear) }
    }

    /// The text of the search field: read from the state, and reported to the
    /// view model as it is typed.
    private var query: Binding<String> {
        Binding(
            get: { viewModel.state.query },
            set: { viewModel.trigger(.searchQueryChanged($0)) }
        )
    }

    // MARK: - Countries

    /// The countries, as rows of a list: the filters and the banner first,
    /// then each letter's heading and the card of its countries.
    private func countryList(_ sections: [CountryListViewState.Section], state: CountryListViewState) -> some View {
        // The index is a shortcut for the eye and the thumb. At the accessibility
        // text sizes its letters would not fit the height of the screen, and
        // VoiceOver moves between the headings instead.
        let index = dynamicTypeSize.isAccessibilitySize ? [] : sections.map(\.title)
        let trailing = index.isEmpty ? Spacing.spacing20 : Self.indexInset

        return ScrollViewReader { proxy in
            List {
                header(of: state)
                    .listRowInsets(Self.rowInsets(bottom: Spacing.spacing16, trailing: trailing))
                    .plainListRow()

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
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, .zero)
            .contentMargins(.bottom, Spacing.spacing8, for: .scrollContent)
            .overlay(alignment: .trailing) {
                if !index.isEmpty {
                    SectionIndexView(titles: index) { title in
                        proxy.scrollTo(title, anchor: .top)
                    }
                }
            }
        }
    }

    // MARK: - Other states

    /// What is shown instead of countries, under the filters and the banner.
    /// It fills the screen, and scrolls when it is taller.
    private func statePage(_ content: CountryListViewState.Content, state: CountryListViewState) -> some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.spacing16) {
                    header(of: state)
                    stateView(content)
                }
                .padding(.horizontal, Spacing.spacing20)
                .padding(.bottom, Spacing.spacing24)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
        }
    }

    // MARK: - Header

    private func header(of state: CountryListViewState) -> some View {
        VStack(alignment: .leading, spacing: Spacing.spacing16) {
            filters(selected: state.filter)
            if let banner = state.banner {
                bannerView(banner)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Filters

    private func filters(selected: CountryListFilter) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.spacing8))
            : AnyLayout(HStackLayout(spacing: Spacing.spacing8))

        return layout {
            StyleFilterChip(.filterAll, isSelected: selected == .all) {
                viewModel.trigger(.filterSelected(.all))
            }
            StyleFilterChip(.filterFavorites, icon: .starFilled, isSelected: selected == .favorites) {
                viewModel.trigger(.filterSelected(.favorites))
            }
        }
    }

    // MARK: - Banner

    @ViewBuilder
    private func bannerView(_ banner: CountryListViewState.Banner) -> some View {
        switch banner {
        case let .offline(savedAt):
            StyleBanner(
                type: .warning,
                icon: .offline,
                title: .bannerOfflineTitle,
                message: .bannerOfflineMessage(SavedDateText.text(for: savedAt))
            )
        case let .refreshFailed(savedAt):
            StyleBanner(
                type: .warning,
                icon: .info,
                title: .bannerRefreshFailedTitle,
                message: .bannerRefreshFailedMessage(SavedDateText.text(for: savedAt))
            )
        }
    }

    // MARK: - States

    @ViewBuilder
    private func stateView(_ content: CountryListViewState.Content) -> some View {
        switch content {
        case .loading:
            CountryListSkeletonView()
        case .countries:
            // Countries are rows of the list: see `countryList`.
            EmptyView()
        case .empty(.noCountries):
            CountriesStateView(
                icon: .globe,
                title: .emptyCountriesTitle,
                message: .emptyCountriesMessage,
                action: CountriesStateView.Action(title: .actionReload) { viewModel.trigger(.retry) }
            )
        case .empty(.noFavorites):
            CountriesStateView(icon: .star, title: .emptyFavoritesTitle, message: .emptyFavoritesMessage)
        case let .empty(.noMatches(query)):
            ContentUnavailableView.search(text: query)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            CountriesStateView(
                icon: error.icon,
                title: .errorTitle,
                message: error.message,
                detail: error.detail,
                action: CountriesStateView.Action(title: .actionTryAgain) { viewModel.trigger(.retry) }
            )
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
