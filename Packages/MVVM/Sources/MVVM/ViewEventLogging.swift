/// Returns a log-safe name for `value`, hiding any associated data.
///
/// For an `enum` it returns the matched case's label (e.g. `"search"` for
/// `.search(text: "secret")`) — never the associated values, so payloads that
/// may hold sensitive input don't leak into logs. For anything else it returns
/// the type name.
public func logSafeCaseName(of value: Any) -> String {
    let mirror = Mirror(reflecting: value)
    guard mirror.displayStyle == .enum else {
        return String(describing: type(of: value))
    }
    return mirror.children.first?.label ?? String(describing: value)
}

public extension ViewEvent {
    /// A log-safe description of the event: the case name only, without any
    /// associated values. Safe to include in analytics and log lines.
    var logDescription: String {
        logSafeCaseName(of: self)
    }
}
