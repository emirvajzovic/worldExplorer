# Networking

A small, protocol-first HTTP layer over `URLSession`. You describe endpoints as
values, hand them to a `Sendable` provider, and get back decoded models — with a
pluggable interceptor for auth, signing, and automatic retry on `401`.

```swift
import Networking
```

## Why use it

- **One injectable seam.** Depend on the `NetworkProvider` protocol, not
  `URLSession`. Swap in `StandardNetworkProvider` for real calls and
  `NetworkProviderMock` (from `NetworkingMocks`) in tests.
- **Endpoints as values.** A `NetworkRequest` is a plain `Sendable` value —
  usually an `enum` of routes — so requests are easy to build, pass around, and
  assert on.
- **Auth without ceremony.** A `NetworkInterceptor` adapts every outgoing
  request and can refresh credentials and replay on `401`. `TokenAuthInterceptor`
  does bearer-token refresh out of the box.
- **Swift 6 concurrency, safe by construction.** The whole surface is `Sendable`,
  so a single provider can be shared across actors and tasks; the token
  interceptor is an `actor`, so concurrent refreshes can't race.

## Concepts

```
        NetworkRequest                       Decodable & Sendable
  (path, method, headers,                           model
   queryParameters, body)
             │                                        ▲
             ▼                                        │
     ┌──────────────────┐   adapt / retry   ┌───────────────────┐
     │ NetworkProvider  │ ────────────────▶ │ NetworkInterceptor │
     │  (URLSession)    │ ◀──────────────── │  (auth, signing)   │
     └──────────────────┘                   └───────────────────┘
```

- **`NetworkRequest`** — a `Sendable` description of one call: `path`, `method`,
  `headers`, `queryParameters`, `body`. `queryParameters` is empty unless the
  request provides it.
- **`HTTPMethod`** — `.get` / `.post` / `.put` / `.patch` / `.delete`.
- **`NetworkProvider`** — the `Sendable` protocol that performs a request and
  decodes the response. Default implementation: `StandardNetworkProvider`.
- **`NetworkInterceptor`** — a hook to `adapt(_:)` requests before they're sent
  and `retry(_:dueTo:data:)` them after a `401`.
- **`NetworkError`** — `invalidURL`, `noData`, `decodingError`, `encodingError`,
  `serverError(statusCode:)`, `unknownError`.

## 1. Describe your endpoints

```swift
import Networking
import Foundation

enum UserAPI: NetworkRequest {
    case profile(id: Int)
    case search(name: String)
    case updateName(id: Int, name: String)

    var path: String {
        switch self {
        case let .profile(id):        return "users/\(id)"
        case .search:                 return "users"
        case let .updateName(id, _):  return "users/\(id)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .profile, .search:  return .get
        case .updateName:        return .patch
        }
    }

    var headers: [String: String] { ["Content-Type": "application/json"] }

    // Optional: a request that does not provide it has no query.
    var queryParameters: [String: String] {
        switch self {
        case let .search(name):       return ["name": name]
        case .profile, .updateName:   return [:]
        }
    }

    var body: Data? {
        switch self {
        case .profile, .search:
            return nil
        case let .updateName(_, name):
            return try? JSONEncoder().encode(["name": name])
        }
    }
}
```

## 2. Make requests

`request(_:)` decodes the body into any `Decodable & Sendable` type; the
discarding overload ignores it; `get(url:…)` fetches raw `Data` from an absolute
URL.

```swift
struct User: Decodable, Sendable { let id: Int; let name: String }

let provider = StandardNetworkProvider(baseURL: URL(string: "https://api.example.com"))

// Decode into a model
let user: User = try await provider.request(UserAPI.profile(id: 42))

// The request's query parameters go on the URL: …/users?name=Ada
let matches: [User] = try await provider.request(UserAPI.search(name: "Ada"))

// Fire-and-forget (throws on non-2xx)
try await provider.request(UserAPI.updateName(id: 42, name: "Ada"))

// Raw GET of an absolute URL, outside the base URL
let data = try await provider.get(
    url: "https://api.example.com/search",
    headers: ["Accept": "application/json"],
    queryParameters: ["q": "swift"]
)
```

Any non-2xx response throws `NetworkError.serverError(statusCode:)`; a body that
fails to decode throws `NetworkError.decodingError`.

## 3. Attach auth with an interceptor

`TokenAuthInterceptor` stamps `Authorization: Bearer <token>` on every request,
and on a `401` it calls your async provider for a fresh token and **replays the
request once**:

```swift
let interceptor = TokenAuthInterceptor(accessToken: currentToken) {
    try await authService.refreshedAccessToken()   // called on 401
}

let provider = StandardNetworkProvider(
    baseURL: URL(string: "https://api.example.com"),
    interceptor: interceptor
)
```

Write your own by conforming to `NetworkInterceptor`. If it holds mutable state
(a rotating token, a nonce…), make it an `actor` so concurrent requests can't
race — `TokenAuthInterceptor` is one.

## Testing

Depend on the `NetworkProvider` protocol and inject `NetworkProviderMock` from
the `NetworkingMocks` product. The mocks are `actor`s, so configure their stubs
with the `set…` methods and read recorded calls with `await`:

```swift
import Networking
import NetworkingMocks

let provider = NetworkProviderMock()
await provider.setRequestDecodableReturnValue(User(id: 1, name: "Ada"))

let user: User = try await provider.request(UserAPI.profile(id: 1))
#expect(await provider.requestDecodableCallsCount == 1)
```

To test code that talks to `StandardNetworkProvider` end to end, back its
`URLSession` with a custom `URLProtocol` — see `Tests/NetworkingTests` for a
ready-made stub server.

## Concurrency

The module builds in the **Swift 6 language mode with strict concurrency**.

- `NetworkRequest`, `HTTPMethod`, `NetworkProvider`, and `NetworkInterceptor` are
  all `Sendable`. `request(_:)` returns `Decodable & Sendable`, so a decoded
  value can cross back to whichever actor awaited it.
- `StandardNetworkProvider` is a `Sendable` `final class` — all of its stored
  state is immutable — so one instance can back an entire app and be shared
  across actors and tasks.
- Interceptors that mutate state should be `actor`s. `TokenAuthInterceptor` is,
  so concurrent `401`s serialize their refreshes instead of racing on the token.

## Requirements

- iOS 17+
- Swift 6.0 toolchain
