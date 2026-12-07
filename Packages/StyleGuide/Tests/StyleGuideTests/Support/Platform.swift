import Foundation

/// What the system the tests run on offers, read from the system itself and
/// not from the code under test.
enum Platform {
    /// Liquid Glass arrived with iOS 26.
    static var hasLiquidGlass: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
    }
}
