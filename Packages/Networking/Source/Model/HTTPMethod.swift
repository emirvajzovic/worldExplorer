/// The HTTP verb used for a ``NetworkRequest``.
///
/// A plain value type; ``Sendable`` so requests can be built on one actor and
/// executed on another.
public enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}
