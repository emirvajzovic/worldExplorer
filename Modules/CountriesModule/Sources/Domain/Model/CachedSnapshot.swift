/// The list of countries the device holds, and whether it still counts as current.
public struct CachedSnapshot: Equatable, Sendable {
    public let snapshot: CountrySnapshot
    /// `true` while the list is a complete answer of the network that is not
    /// older than ``CountriesConfiguration/listValidity``. A list that is not
    /// valid can be shown, and the network is asked for a newer one.
    public let isValid: Bool

    public init(snapshot: CountrySnapshot, isValid: Bool) {
        self.snapshot = snapshot
        self.isValid = isValid
    }
}
