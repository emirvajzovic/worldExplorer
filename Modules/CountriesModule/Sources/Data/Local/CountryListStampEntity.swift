import Foundation
import SwiftData

/// When the saved list was fetched. The database holds one, or none while
/// nothing is saved.
@Model
final class CountryListStampEntity {
    var fetchedAt: Date

    init(fetchedAt: Date) {
        self.fetchedAt = fetchedAt
    }
}
