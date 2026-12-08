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

    public func addFavorite(code: String) async {
        codes.insert(code)
    }

    public func removeFavorite(code: String) async {
        codes.remove(code)
    }
}
