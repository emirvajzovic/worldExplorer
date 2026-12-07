import SwiftUI

/// Stands in for the feature's first screen until the country list exists.
public struct CountriesPlaceholderView: View {
    public init() {}

    public var body: some View {
        Text(.countriesTitle)
    }
}
