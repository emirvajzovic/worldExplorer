import SwiftUI
import Testing
import UIKit
@testable import StyleGuide

@MainActor
@Suite
struct IconTests {
    struct Row: Sendable {
        let icon: Icon
        let systemName: String
    }

    /// The icons of the design, and the SF Symbol each one is today.
    nonisolated static let rows = [
        Row(icon: .search, systemName: "magnifyingglass"),
        Row(icon: .close, systemName: "xmark"),
        Row(icon: .back, systemName: "chevron.backward"),
        Row(icon: .chevron, systemName: "chevron.forward"),
        Row(icon: .star, systemName: "star"),
        Row(icon: .starFilled, systemName: "star.fill"),
        Row(icon: .globe, systemName: "globe"),
        Row(icon: .people, systemName: "person.2"),
        Row(icon: .capital, systemName: "building.columns"),
        Row(icon: .pin, systemName: "mappin"),
        Row(icon: .offline, systemName: "wifi.slash"),
        Row(icon: .info, systemName: "info.circle"),
    ]

    @Test
    func scaleIsExact() {
        #expect(Icon.allCases == Self.rows.map(\.icon))
    }

    @Test(arguments: rows)
    func iconIsItsSystemSymbol(row: Row) {
        #expect(row.icon.systemName == row.systemName)
    }

    /// A misspelt symbol name draws nothing and fails nowhere else.
    @Test(arguments: Icon.allCases)
    func iconExistsInTheSystem(icon: Icon) {
        #expect(UIImage(systemName: icon.systemName) != nil)
    }

    @Test(arguments: Icon.allCases)
    func imageDrawsTheIcon(icon: Icon) throws {
        let image = icon.image.font(Typography.titleLarge.font).foregroundStyle(Palette.textPrimary.color)
        let bitmap = try ViewProbe.bitmap(of: image.padding(Spacing.spacing4).background(Color.white))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary)))
    }

    /// The two halves of an on/off pair differ in shape, not only in colour.
    @Test
    func starAndStarFilledAreDifferentSymbols() {
        #expect(Icon.star.systemName != Icon.starFilled.systemName)
    }

    @Test
    func everyIconHasItsOwnSymbol() {
        #expect(Set(Icon.allCases.map(\.systemName)).count == Icon.allCases.count)
    }
}
