# Database

A small, **concurrency-safe** door to a SwiftData store. One `DatabaseProvider` can be shared across any number of tasks: all work runs on a single model actor, and persistent models never leave it, so the whole type participates in Swift 6 strict-concurrency checking.

## Concurrency model

- **`DatabaseProvider` is `Sendable` and every operation is `async`.**
- **Models stay inside.** A `@Model` class is not `Sendable`. You pass a closure that receives the `ModelContext`; it fetches, inserts or deletes there and returns plain `Sendable` values, such as your domain models.
- **Reads and writes are serialized.** Two closures never run at the same time.

## Concepts

- **`DatabaseProvider`** — the protocol: `read` and `write`.
- **`StandardDatabaseProvider`** — the default `actor` implementation over a `ModelContainer`.
- **`DatabaseStorage`** — where the data lives: `.disk(name:)` (a file in Application Support) or `.memory`.
- **`DatabaseError`** — `.unavailable(reason:)` when the store cannot be opened.

## Usage

```swift
import Database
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

let database = StandardDatabaseProvider(models: [NoteEntity.self], storage: .disk(name: "Notes"))

// Write: the closure's changes are saved when it returns.
try await database.write { context in
    context.insert(NoteEntity(id: "1", text: "Hello"))
}

// Read: map the models to Sendable values before returning.
let texts = try await database.read { context in
    try context.fetch(FetchDescriptor<NoteEntity>()).map(\.text)
}
```

- A `write` whose closure throws saves nothing: its changes are rolled back and the error is rethrown.
- Inserting a model whose `@Attribute(.unique)` value is already stored replaces the stored one.
- The store is opened on first use, so creating a provider never throws. A store that cannot be opened surfaces as `DatabaseError.unavailable` from `read` or `write`.

## Testing

Use the real provider in memory; no mock is needed:

```swift
let database = StandardDatabaseProvider(models: [NoteEntity.self], storage: .memory)
```

Every `.memory` provider has a store of its own.

## Known limitations

- No schema versioning or migration plan is wired through; the store holds the models it is given.
- Changes made inside `read` are not saved, and are not rolled back either: do not modify models there.
