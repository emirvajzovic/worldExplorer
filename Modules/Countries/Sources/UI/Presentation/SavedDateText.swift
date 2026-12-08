import Foundation

/// The time a list was saved, as it reads inside a sentence: "today at 09:41",
/// "yesterday at 18:05", or a date with its time. The words and the clock
/// follow the person's language and region.
enum SavedDateText {
    static func text(for date: Date, locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        formatter.formattingContext = .middleOfSentence
        return formatter.string(from: date)
    }
}
