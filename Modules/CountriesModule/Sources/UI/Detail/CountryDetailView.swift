import MVVM
import StyleGuide
import SwiftUI

/// The detail screen of one country: its flag and names, four facts, its
/// currencies, languages and the countries on its borders — and the states
/// around them: loading, failed, and shown-but-not-refreshed.
///
/// The navigation bar is the system's, so the back button and the swipe back
/// work as everywhere else. Once the header has scrolled under the bar, the
/// bar shows the small header: the flag beside the name and official name.
struct CountryDetailView<VM: ViewModel>: View
where VM.State == CountryDetailViewState, VM.Event == CountryDetailViewEvent {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The bottom of the navigation bar, and of the large header, on screen.
    @State private var barBottom: CGFloat = .zero
    @State private var headerBottom: CGFloat = .infinity
    /// The height of the screen between the bars: the room of a state that is
    /// not the country.
    @State private var pageHeight: CGFloat = .zero

    private let viewModel: VM

    init(viewModel: VM) {
        self.viewModel = viewModel
    }

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, Metrics.edge)
                .padding(.bottom, Metrics.belowContent)
        }
        .scrollIndicators(.hidden)
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.frame(in: .global).minY + geometry.safeAreaInsets.top
        } action: { barBottom = $0 }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.height - geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom
        } action: { pageHeight = $0 }
        .background(Palette.background.color)
        .navigationTitle(viewModel.state.title ?? String())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { compactHeader }
            ToolbarItem(placement: .topBarTrailing) { favoriteButton }
        }
        .onAppear { viewModel.trigger(.onAppear) }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.content {
        case .loading:
            ProgressView()
                .accessibilityLabel(viewModel.state.loadingAccessibilityLabel)
                .frame(maxWidth: .infinity, minHeight: pageHeight)
        case let .details(details):
            detailsView(details)
        case let .message(message):
            messageView(message)
                .frame(maxWidth: .infinity, minHeight: pageHeight)
        }
    }

    // MARK: - Details

    private func detailsView(_ details: CountryDetailViewState.Details) -> some View {
        VStack(alignment: .leading, spacing: Metrics.betweenSections) {
            header(details.header)
            banner
            facts(details.facts)
            section(details.currencies) { currencies in
                ForEach(currencies) { currencyRow($0) }
            }
            section(details.languages) { languages in
                StyleFlowLayout {
                    ForEach(languages, id: \.self) { StyleTag($0) }
                }
                .padding(Metrics.inCard)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardRow(.only)
            }
            section(details.borders) { borders in
                ForEach(borders) { borderRow($0) }
            }
        }
        .padding(.top, Metrics.aboveHeader)
    }

    /// The flag and the names, and beside them the sign that the server is
    /// still being asked about the country shown.
    private func header(_ header: CountryDetailViewState.Header) -> some View {
        StyleDetailHeader(title: header.name, subtitle: header.officialName) {
            FlagView(flag: header.flag, size: .large, retry: viewModel.state.imageRetry)
        }
        .overlay(alignment: .topTrailing) {
            if viewModel.state.showsRefreshIndicator {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel(viewModel.state.refreshingAccessibilityLabel)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { headerBottom = $0 }
        .onDisappear { headerBottom = .infinity }
    }

    @ViewBuilder
    private var banner: some View {
        if let banner = viewModel.state.banner {
            StyleBanner(type: .warning, icon: banner.icon, title: banner.title, message: banner.message)
        }
    }

    /// The facts two by two, the tiles of a row as tall as each other. At the
    /// accessibility text sizes each tile has a row of its own.
    private func facts(_ facts: [CountryDetailViewState.Fact]) -> some View {
        let columns = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        let rows = stride(from: .zero, to: facts.count, by: columns).map { start in
            Array(facts[start ..< min(start + columns, facts.count)])
        }

        return Grid(horizontalSpacing: Metrics.betweenTiles, verticalSpacing: Metrics.betweenTiles) {
            ForEach(rows.indices, id: \.self) { index in
                GridRow {
                    ForEach(rows[index]) { fact in
                        StyleStatTile(icon: fact.icon, label: fact.label, value: fact.value, detail: fact.detail)
                    }
                }
            }
        }
    }

    /// A titled card, or the note that stands in for it when there is nothing
    /// to list.
    private func section<Item: Equatable & Sendable>(
        _ section: CountryDetailViewState.Section<Item>,
        @ViewBuilder card: ([Item]) -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Metrics.belowHeading) {
            StyleSectionHeader(section.title)
                .padding(.leading, Spacing.spacing4)
            if let note = section.note {
                StyleLabel(note, typography: .body, color: .textSecondary)
                    .padding(Metrics.inCard)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardRow(.only)
            } else {
                VStack(spacing: .zero) {
                    card(section.items)
                }
            }
        }
    }

    private func currencyRow(_ currency: CountryDetailViewState.Currency) -> some View {
        HStack(spacing: Spacing.spacing12) {
            StyleIconBadge(text: currency.symbol, size: .small)
            VStack(alignment: .leading, spacing: Spacing.spacing2) {
                StyleLabel(currency.name, typography: .bodyEmphasized)
                StyleLabel(currency.code, typography: .caption, color: .textSecondary)
            }
            Spacer(minLength: .zero)
        }
        .padding(.horizontal, Metrics.inCard)
        .padding(.vertical, Spacing.spacing12)
        .accessibilityElement(children: .combine)
        .cardRow(currency.position)
    }

    private func borderRow(_ border: CountryDetailViewState.Border) -> some View {
        StyleListRow(leading: border.flagEmoji, title: border.name) {
            viewModel.trigger(.borderSelected(code: border.code))
        }
        .accessibilityIdentifier(Self.borderIdentifier(for: border.code))
        .cardRow(border.position)
    }

    static func borderIdentifier(for code: String) -> String {
        "border-\(code)"
    }

    // MARK: - Other states

    /// A message's one action is always to try again.
    private func messageView(_ message: CountryDetailViewState.Message) -> some View {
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

    // MARK: - Navigation bar

    /// The small header, once the large one has scrolled under the bar. It
    /// keeps its room while hidden, so the bar does not change its layout.
    @ViewBuilder
    private var compactHeader: some View {
        if case let .details(details) = viewModel.state.content {
            let isShown = headerBottom <= barBottom
            StyleDetailHeader(title: details.header.name, subtitle: details.header.officialName, size: .compact) {
                FlagView(flag: details.header.flag, size: .small, retry: viewModel.state.imageRetry)
            }
            .opacity(isShown ? 1 : .zero)
            .accessibilityHidden(!isShown)
            .animation(.default, value: isShown)
        }
    }

    /// The star: filled for a favorite. Its label says what a tap does.
    @ViewBuilder
    private var favoriteButton: some View {
        if let favorite = viewModel.state.favorite {
            Button {
                viewModel.trigger(.favoriteToggled)
            } label: {
                favorite.icon.image
                    .foregroundStyle(Palette.favorite.color)
            }
            .accessibilityLabel(favorite.accessibilityLabel)
            .accessibilityIdentifier(Self.favoriteButtonIdentifier)
        }
    }

    static var favoriteButtonIdentifier: String {
        "detail-favorite-button"
    }
}

/// The distances of the screen.
private enum Metrics {
    /// From the edge of the screen to the content.
    static let edge = Spacing.spacing20
    /// Above the header, under the bar.
    static let aboveHeader = Spacing.spacing8
    /// Between the header, the facts and each section.
    static let betweenSections = Spacing.spacing24
    /// Between two tiles of facts.
    static let betweenTiles = Spacing.spacing12
    /// Under a section's heading.
    static let belowHeading = Spacing.spacing8
    /// Inside a card, around what it holds.
    static let inCard = Spacing.spacing16
    /// Under everything the screen scrolls.
    static let belowContent = Spacing.spacing24
}

// MARK: - Previews

#if DEBUG
    private typealias PreviewModel = PreviewViewModel<
        CountryDetailViewState, CountryDetailViewEvent, CountryDetailViewModelEvent
    >

    @MainActor
    private func detailPreview(_ state: CountryDetailViewState) -> some View {
        NavigationStack {
            CountryDetailView<PreviewModel>(viewModel: PreviewModel(state: state))
        }
    }

    #Preview("Germany") {
        detailPreview(.previewGermany)
    }

    #Preview("Switzerland") {
        detailPreview(.previewSwitzerland)
    }

    #Preview("Germany — dark, largest text size") {
        detailPreview(.previewGermany)
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }

    #Preview("No borders, no subregion") {
        detailPreview(.previewIsland)
    }

    #Preview("Saved — the server is still asked") {
        detailPreview(.previewRefreshing)
    }

    #Preview("Saved — offline") {
        detailPreview(.previewOfflineSaved)
    }

    #Preview("Loading") {
        detailPreview(.previewLoading)
    }

    #Preview("Failed — offline") {
        detailPreview(.previewFailedOffline)
    }
#endif
