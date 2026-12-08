import SwiftData

@Model
final class NoteEntity {
    @Attribute(.unique) var id: String
    var text: String

    init(id: String, text: String) {
        self.id = id
        self.text = text
    }
}
