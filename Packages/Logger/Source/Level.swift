public enum Level: String, CaseIterable, Sendable {
    case debug, info, warning, error

    /// Numeric severity used for threshold filtering. Comparing raw values
    /// would order levels alphabetically (debug < error < info < warning),
    /// silently dropping errors under an `.info` threshold.
    public var severity: Int {
        switch self {
        case .debug: return 0
        case .info: return 1
        case .warning: return 2
        case .error: return 3
        }
    }
}
