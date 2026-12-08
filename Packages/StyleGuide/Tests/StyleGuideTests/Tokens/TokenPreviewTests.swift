#if DEBUG
    import SwiftUI
    import Testing
    import UIKit
    @testable import StyleGuide

    /// The token previews are debug-only pages for looking at the tokens. These
    /// tests keep them usable: every page lays out within a phone's width, at
    /// the default text size and at the largest one.
    @MainActor
    @Suite
    struct TokenPreviewTests {
        enum Group: String, CaseIterable, Sendable {
            case spacing, cornerRadius, typography, palette, icon, styleLabel
            case styleActionButton, styleFilterChip, styleTag, styleCircularButton, styleIconBadge
            case styleSectionHeader, styleBanner
            case styleStateView, styleListRow
            case styleFlowLayout, styleStatTile, styleDetailHeader, styleFlag
            case glass

            @MainActor var view: AnyView {
                switch self {
                case .spacing: AnyView(SpacingPreview())
                case .cornerRadius: AnyView(CornerRadiusPreview())
                case .typography: AnyView(TypographyPreview())
                case .palette: AnyView(PalettePreview())
                case .icon: AnyView(IconPreview())
                case .styleLabel: AnyView(StyleLabelPreview())
                case .styleActionButton: AnyView(StyleActionButtonPreview())
                case .styleFilterChip: AnyView(StyleFilterChipPreview())
                case .styleTag: AnyView(StyleTagPreview())
                case .styleCircularButton: AnyView(StyleCircularButtonPreview())
                case .styleIconBadge: AnyView(StyleIconBadgePreview())
                case .styleSectionHeader: AnyView(StyleSectionHeaderPreview())
                case .styleBanner: AnyView(StyleBannerPreview())
                case .styleStateView: AnyView(StyleStateViewPreview())
                case .styleListRow: AnyView(StyleListRowPreview())
                case .styleFlowLayout: AnyView(StyleFlowLayoutPreview())
                case .styleStatTile: AnyView(StyleStatTilePreview())
                case .styleDetailHeader: AnyView(StyleDetailHeaderPreview())
                case .styleFlag: AnyView(StyleFlagPreview())
                case .glass: AnyView(GlassPreview())
                }
            }
        }

        static let width: CGFloat = 390

        static func fittingSize(_ group: Group, _ size: DynamicTypeSize) -> CGSize {
            UIHostingController(rootView: group.view.dynamicTypeSize(size))
                .sizeThatFits(in: CGSize(width: width, height: 100_000))
        }

        @Test(arguments: Group.allCases, [DynamicTypeSize.large, .accessibility5])
        func previewFitsAPhoneWidth(group: Group, size: DynamicTypeSize) {
            let fitting = Self.fittingSize(group, size)
            #expect(fitting.height > 0)
            #expect(fitting.width <= Self.width)
        }

        @Test(arguments: Group.allCases)
        func previewGrowsWithTheTextSize(group: Group) {
            #expect(Self.fittingSize(group, .accessibility5).height > Self.fittingSize(group, .large).height)
        }
    }
#endif
