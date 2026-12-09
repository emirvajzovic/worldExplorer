import Foundation
import SwiftData

/// When the saved list was fetched, and whether it holds every country. The
/// database holds one, or none while nothing is saved.
@Model
final class CountryListStampEntity {
    var fetchedAt: Date
    /// `false` for a list whose fetch never reached the server's last page.
    /// Optional so that a store written before this was kept still opens: its
    /// list has no value here and counts as complete.
    var isComplete: Bool?

    init(fetchedAt: Date, isComplete: Bool) {
        self.fetchedAt = fetchedAt
        self.isComplete = isComplete
    }
}
