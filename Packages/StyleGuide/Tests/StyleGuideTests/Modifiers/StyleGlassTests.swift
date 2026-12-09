import SwiftUI
import Testing
@testable import StyleGuide

/// `StyleGlass` stands for the system's `Glass` on every version of the system,
/// so it has to say the same things and turn into the same value.
@Suite
struct StyleGlassTests {
    // MARK: - The value

    @Test
    func kindsAreDistinct() {
        #expect(Set([StyleGlass.regular, .clear, .identity]).count == 3)
    }

    @Test
    func glassIsPlainUntilToldOtherwise() {
        for glass in [StyleGlass.regular, .clear, .identity] {
            #expect(glass.tintColor == nil)
            #expect(!glass.isInteractive)
        }
    }

    @Test
    func interactiveTurnsOnAndOff() {
        #expect(StyleGlass.regular.interactive().isInteractive)
        #expect(StyleGlass.regular.interactive(true).isInteractive)
        #expect(!StyleGlass.regular.interactive().interactive(false).isInteractive)
        #expect(StyleGlass.regular.interactive() != .regular)
    }

    @Test
    func tintIsSetAndRemoved() {
        #expect(StyleGlass.regular.tint(.accent).tintColor == .accent)
        #expect(StyleGlass.regular.tint(.accent).tint(nil) == .regular)
        #expect(StyleGlass.regular.tint(.accent) != .regular.tint(.favorite))
    }

    @Test
    func modifiersKeepTheKindAndEachOther() {
        let glass = StyleGlass.clear.tint(.accentSoft).interactive()
        #expect(glass.tintColor == .accentSoft)
        #expect(glass.isInteractive)
        #expect(glass != StyleGlass.regular.tint(.accentSoft).interactive())
    }

    // MARK: - Before iOS 26

    struct StandInRow: Sendable {
        let glass: StyleGlass
        let standIn: Palette?
    }

    static let standIns = [
        StandInRow(glass: .regular, standIn: .card),
        StandInRow(glass: .clear, standIn: .card),
        StandInRow(glass: .identity, standIn: nil),
        StandInRow(glass: .regular.interactive(), standIn: .card),
        StandInRow(glass: .regular.tint(.accent), standIn: .accent),
        StandInRow(glass: .clear.tint(.warningBackground), standIn: .warningBackground),
        StandInRow(glass: .identity.tint(.accent), standIn: nil),
    ]

    @Test(arguments: standIns)
    func glassHasAColorToStandInForIt(row: StandInRow) {
        #expect(row.glass.standIn == row.standIn)
    }

    // MARK: - From iOS 26

    @available(iOS 26.0, *)
    @Test
    func kindBecomesTheSystemsGlassOfThatKind() {
        #expect(StyleGlass.regular.systemGlass == Glass.regular)
        #expect(StyleGlass.clear.systemGlass == Glass.clear)
        #expect(StyleGlass.identity.systemGlass == Glass.identity)
    }

    @available(iOS 26.0, *)
    @Test
    func interactiveAndTintCarryOverToTheSystemsGlass() {
        #expect(StyleGlass.regular.interactive().systemGlass == Glass.regular.interactive())
        #expect(StyleGlass.regular.interactive().systemGlass != Glass.regular)
        #expect(StyleGlass.regular.tint(.accent).systemGlass == Glass.regular.tint(Palette.accent.color))
        #expect(StyleGlass.regular.tint(.accent).systemGlass != Glass.regular)
        #expect(
            StyleGlass.clear.tint(.favorite).interactive().systemGlass
                == Glass.clear.tint(Palette.favorite.color).interactive()
        )
    }
}
