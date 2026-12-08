import CountriesDomain

public actor StubFavoritesRepository: FavoritesRepository {
    private var codes: Set<String>

    public init(codes: Set<String> = []) {
        self.codes = codes
    }

    public func setCodes(_ codes: Set<String>) {
        self.codes = codes
    }

    public func favoriteCodes() async -> Set<String> {
        codes
    }
}
