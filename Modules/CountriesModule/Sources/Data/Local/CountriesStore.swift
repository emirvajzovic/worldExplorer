import CountriesDomain

/// The list of countries saved on the device.
public protocol CountriesStore: Sendable {
    /// The saved list; nil when nothing was saved, or it cannot be read.
    func savedSnapshot() async -> CountrySnapshot?
    /// Makes the saved list this one: its countries in its order, and its time.
    /// A list that cannot be written is not saved; what was saved before stays.
    func save(_ snapshot: CountrySnapshot) async
}
