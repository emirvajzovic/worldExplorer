# Cache

A small, **concurrency-safe** key/value cache. One `Cache` instance can be shared across any number of tasks with no external locking: the default implementation is a Swift `actor`, so every read and write is serialized automatically and the whole type participates in Swift 6 strict-concurrency checking. Storage backend (memory or disk) and expiration policy (TTL / TTI) are pluggable.

## Concurrency model

- **`Cache` is `Sendable` and every operation is `async`.** Conforming types serialize their state behind an actor, so callers `await` each call and never reach for a lock or dispatch queue of their own.
- **Values must be `Sendable`.** They cross an isolation boundary on the way in and out. Retrieval is generic, so you get your concrete type back:

```swift
await cache.insert(user, forKey: "current-user")
let user: User? = await cache.value(forKey: "current-user")   // type inferred from the binding
```

- **Backends and policies are cache-owned.** They are transferred into the cache (`sending`) and thereafter isolated by it, so `Storage` and `CachePolicy` implementations can be plain, non-thread-safe value holders.

## Concepts

- **`Cache`** — the protocol: `insert`, `value`, `isEmpty`, `removeValue`, `removeAll`, all `async`.
- **`StandardCache`** — the default `actor` implementation. Composes a `Storage` with an optional `CachePolicy`.
- **`Storage`** — *where* values live. `MemoryStorage` (dictionary, lost on deinit) or `FileStorage` (one file per value, on disk).
- **`CachePolicy`** — *when* values expire. `TTLPolicy` (time-to-live) or `TTIPolicy` (time-to-idle). Omit it and values never expire.

## Usage

### In-memory cache

```swift
import Cache

let cache = StandardCache()               // MemoryStorage, no expiration

await cache.insert(42, forKey: "answer")
let answer: Int? = await cache.value(forKey: "answer")   // 42

await cache.removeValue(forKey: "answer")
await cache.removeAll()
let empty = await cache.isEmpty()         // true
```

### With expiration

```swift
// Values live for 5 minutes after they are written.
let cache = StandardCache(policy: TTLPolicy(ttl: 300))
```

`TTLPolicy` expires a value a fixed interval after it is inserted. `TTIPolicy` expires it a fixed interval after it was last marked active. An expired value is reported as missing on read (`value(forKey:)` returns `nil`).

### On-disk cache

```swift
let cache = StandardCache(
    storage: FileStorage(storageDirectory: .cache),   // Library/Caches
    policy: TTLPolicy(ttl: 3600)
)
```

`FileStorage` can write into `.cache` (evictable by the OS), `.document` (backed up by iCloud), or `.temporary` (auto-cleaned).

### Injecting a custom backend or policy

`Storage` and `CachePolicy` are protocols — conform your own type and pass it in:

```swift
let cache = StandardCache(storage: MyRedisStorage(), policy: MyPolicy())
```

## Testing

The `CacheMocks` product ships spies for all three protocols — `CacheMock` (an `actor`, so read its recorded state with `await`), `StorageMock`, and `CachePolicyMock`. Link it from test targets only.

```swift
import Cache
import CacheMocks

let policy = CachePolicyMock()
policy.isItemExpiredReturnValue = true
let cache = StandardCache(policy: policy)   // every read now behaves as expired
```

## Known limitations

- **`FileStorage` reliably persists `NSCoding`-compatible values** — Foundation types and bridged Swift primitives (`String`, `Int`, `Array`/`Dictionary` of those). Pure-Swift `Codable`-only structs are serialized but cannot be reconstructed to their original type on read; wrap them in an `NSCoding` type or serialize to `Data` yourself before caching.
- **`TTIPolicy` treats "active" as "inserted"** — the cache marks a value active on insert, not on every read, so it currently behaves like `TTLPolicy`. Read-refresh is not yet wired through.
- Expired values are hidden on read but not proactively evicted from storage until the key is written or removed again.
