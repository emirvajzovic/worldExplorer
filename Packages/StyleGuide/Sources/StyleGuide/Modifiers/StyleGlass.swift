import SwiftUI

/// A kind of glass for `glass(_:in:)`.
///
/// It says what SwiftUI's `Glass` says, and is written the same way:
///
/// ```swift
/// .glass(in: .radiusCapsule)                           // regular
/// .glass(.regular.interactive(), in: .radiusCapsule)   // the surface of a button
/// .glass(.clear, in: .radius16)
/// .glass(.regular.tint(.accentSoft), in: .radius16)
/// ```
///
/// SwiftUI's `Glass` exists only from iOS 26, so a view built for earlier
/// systems cannot name it. This type exists on all of them; `glass(_:in:)`
/// turns it into the system's glass where there is one, and into a flat colour
/// where there is not. A tint is a palette token, like every colour in the
/// package.
public struct StyleGlass: Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case regular, clear, identity
    }

    let kind: Kind
    private(set) var tintColor: Palette?
    private(set) var isInteractive = false

    /// The standard glass.
    public static let regular = StyleGlass(kind: .regular)

    /// A more transparent glass, for surfaces over pictures. Before iOS 26 it
    /// looks like `regular`.
    public static let clear = StyleGlass(kind: .clear)

    /// No glass at all: the view is left as it is, on every system.
    public static let identity = StyleGlass(kind: .identity)

    /// This glass, tinted with a colour token; `nil` removes the tint.
    public func tint(_ color: Palette?) -> StyleGlass {
        var glass = self
        glass.tintColor = color
        return glass
    }

    /// This glass, reacting to touches as the surface of a control does. It has
    /// no effect before iOS 26.
    public func interactive(_ isEnabled: Bool = true) -> StyleGlass {
        var glass = self
        glass.isInteractive = isEnabled
        return glass
    }

    /// The system's glass that this value stands for.
    @available(iOS 26.0, *)
    var systemGlass: Glass {
        var glass: Glass = switch kind {
        case .regular: .regular
        case .clear: .clear
        case .identity: .identity
        }
        if let tintColor {
            glass = glass.tint(tintColor.color)
        }
        if isInteractive {
            glass = glass.interactive()
        }
        return glass
    }

    /// The colour drawn in place of the glass on a system without Liquid Glass:
    /// the tint if there is one, the card colour if not, and nothing for
    /// `identity`.
    var standIn: Palette? {
        switch kind {
        case .regular, .clear: tintColor ?? .card
        case .identity: nil
        }
    }
}
