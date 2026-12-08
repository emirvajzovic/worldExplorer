/// Marks a country as a favorite, on the device.
public protocol AddToFavoritesUseCase: Sendable {
    /// - Parameter code: the country's three-letter code.
    func execute(code: String) async
}
