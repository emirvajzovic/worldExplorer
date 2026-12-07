import SwiftUI

/// The text a component was given: data to show exactly as it is, or an entry
/// of a String Catalog. Components keep it in this form and hand it to
/// `StyleLabel`, so each of them offers the same two initialisers.
enum StyleText {
    case verbatim(String)
    case localized(LocalizedStringResource)

    var text: Text {
        switch self {
        case let .verbatim(string): Text(verbatim: string)
        case let .localized(resource): Text(resource)
        }
    }
}
