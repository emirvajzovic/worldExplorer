/// Takes a country out of the favorites, on the device.
public protocol RemoveFromFavoritesUseCase: Sendable {
    /// - Parameter code: the country's three-letter code.
    func execute(code: String) async
}
