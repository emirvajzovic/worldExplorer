// Hand-authored spies for the Cache module's protocols.
//
// The `Cache` protocol is `Sendable` with `async` requirements, so `CacheMock`
// is an `actor` (inspect its recorded state with `await`). `Storage` and
// `CachePolicy` are synchronous and cache-owned, so their mocks are plain
// classes. They are written by hand because a generated mock would not model
// the `async`/actor requirements.

// swiftlint:disable line_length
// swiftlint:disable identifier_name

import Foundation
import Cache

// MARK: - CacheMock

public actor CacheMock: Cache {
    public init() {}

    // insert
    public private(set) var insertCallsCount = 0
    public var insertCalled: Bool { insertCallsCount > 0 }
    public private(set) var insertReceivedArguments: (value: any Sendable, key: String)?
    public private(set) var insertReceivedInvocations: [(value: any Sendable, key: String)] = []
    public var insertClosure: ((any Sendable, String) -> Void)?

    public func insert(_ value: any Sendable, forKey key: String) {
        insertCallsCount += 1
        insertReceivedArguments = (value: value, key: key)
        insertReceivedInvocations.append((value: value, key: key))
        insertClosure?(value, key)
    }

    // value<Value>
    public private(set) var valueCallsCount = 0
    public var valueCalled: Bool { valueCallsCount > 0 }
    public private(set) var valueReceivedKey: String?
    public private(set) var valueReceivedInvocations: [String] = []
    public var valueReturnValue: (any Sendable)?
    public var valueClosure: ((String) -> (any Sendable)?)?

    public func value<Value: Sendable>(forKey key: String) -> Value? {
        valueCallsCount += 1
        valueReceivedKey = key
        valueReceivedInvocations.append(key)
        if let valueClosure {
            return valueClosure(key) as? Value
        }
        return valueReturnValue as? Value
    }

    // isEmpty
    public private(set) var isEmptyCallsCount = 0
    public var isEmptyCalled: Bool { isEmptyCallsCount > 0 }
    public var isEmptyReturnValue = true
    public var isEmptyClosure: (() -> Bool)?

    public func isEmpty() -> Bool {
        isEmptyCallsCount += 1
        return isEmptyClosure?() ?? isEmptyReturnValue
    }

    // removeValue
    public private(set) var removeValueCallsCount = 0
    public var removeValueCalled: Bool { removeValueCallsCount > 0 }
    public private(set) var removeValueReceivedKey: String?
    public private(set) var removeValueReceivedInvocations: [String] = []
    public var removeValueClosure: ((String) -> Void)?

    public func removeValue(forKey key: String) {
        removeValueCallsCount += 1
        removeValueReceivedKey = key
        removeValueReceivedInvocations.append(key)
        removeValueClosure?(key)
    }

    // removeAll
    public private(set) var removeAllCallsCount = 0
    public var removeAllCalled: Bool { removeAllCallsCount > 0 }
    public var removeAllClosure: (() -> Void)?

    public func removeAll() {
        removeAllCallsCount += 1
        removeAllClosure?()
    }
}

// MARK: - StorageMock

public final class StorageMock: Storage {
    public init() {}

    // insert
    public private(set) var insertCallsCount = 0
    public var insertCalled: Bool { insertCallsCount > 0 }
    public private(set) var insertReceivedArguments: (value: Any, key: String)?
    public private(set) var insertReceivedInvocations: [(value: Any, key: String)] = []
    public var insertClosure: ((Any, String) -> Void)?

    public func insert(_ value: Any, forKey key: String) {
        insertCallsCount += 1
        insertReceivedArguments = (value: value, key: key)
        insertReceivedInvocations.append((value: value, key: key))
        insertClosure?(value, key)
    }

    // value
    public private(set) var valueCallsCount = 0
    public var valueCalled: Bool { valueCallsCount > 0 }
    public private(set) var valueReceivedKey: String?
    public private(set) var valueReceivedInvocations: [String] = []
    public var valueReturnValue: Any?
    public var valueClosure: ((String) -> Any?)?

    public func value(forKey key: String) -> Any? {
        valueCallsCount += 1
        valueReceivedKey = key
        valueReceivedInvocations.append(key)
        if let valueClosure {
            return valueClosure(key)
        }
        return valueReturnValue
    }

    // removeValue
    public private(set) var removeValueCallsCount = 0
    public var removeValueCalled: Bool { removeValueCallsCount > 0 }
    public private(set) var removeValueReceivedKey: String?
    public private(set) var removeValueReceivedInvocations: [String] = []
    public var removeValueClosure: ((String) -> Void)?

    public func removeValue(forKey key: String) {
        removeValueCallsCount += 1
        removeValueReceivedKey = key
        removeValueReceivedInvocations.append(key)
        removeValueClosure?(key)
    }

    // removeAll
    public private(set) var removeAllCallsCount = 0
    public var removeAllCalled: Bool { removeAllCallsCount > 0 }
    public var removeAllClosure: (() -> Void)?

    public func removeAll() {
        removeAllCallsCount += 1
        removeAllClosure?()
    }

    // isEmpty
    public private(set) var isEmptyCallsCount = 0
    public var isEmptyCalled: Bool { isEmptyCallsCount > 0 }
    public var isEmptyReturnValue = true
    public var isEmptyClosure: (() -> Bool)?

    public func isEmpty() -> Bool {
        isEmptyCallsCount += 1
        return isEmptyClosure?() ?? isEmptyReturnValue
    }
}

// MARK: - CachePolicyMock

public final class CachePolicyMock: CachePolicy {
    public init() {}

    // itemInserted
    public private(set) var itemInsertedCallsCount = 0
    public var itemInsertedCalled: Bool { itemInsertedCallsCount > 0 }
    public private(set) var itemInsertedReceivedKey: Key?
    public private(set) var itemInsertedReceivedInvocations: [Key] = []
    public var itemInsertedClosure: ((Key) -> Void)?

    public func itemInserted(forKey key: Key) {
        itemInsertedCallsCount += 1
        itemInsertedReceivedKey = key
        itemInsertedReceivedInvocations.append(key)
        itemInsertedClosure?(key)
    }

    // isItemExpired
    public private(set) var isItemExpiredCallsCount = 0
    public var isItemExpiredCalled: Bool { isItemExpiredCallsCount > 0 }
    public private(set) var isItemExpiredReceivedArguments: (key: Key, entryDate: Date)?
    public private(set) var isItemExpiredReceivedInvocations: [(key: Key, entryDate: Date)] = []
    public var isItemExpiredReturnValue = false
    public var isItemExpiredClosure: ((Key, Date) -> Bool)?

    public func isItemExpired(forKey key: Key, entryDate: Date) -> Bool {
        isItemExpiredCallsCount += 1
        isItemExpiredReceivedArguments = (key: key, entryDate: entryDate)
        isItemExpiredReceivedInvocations.append((key: key, entryDate: entryDate))
        if let isItemExpiredClosure {
            return isItemExpiredClosure(key, entryDate)
        }
        return isItemExpiredReturnValue
    }

    // removeItem
    public private(set) var removeItemCallsCount = 0
    public var removeItemCalled: Bool { removeItemCallsCount > 0 }
    public private(set) var removeItemReceivedKey: Key?
    public private(set) var removeItemReceivedInvocations: [Key] = []
    public var removeItemClosure: ((Key) -> Void)?

    public func removeItem(forKey key: Key) {
        removeItemCallsCount += 1
        removeItemReceivedKey = key
        removeItemReceivedInvocations.append(key)
        removeItemClosure?(key)
    }

    // removeAll
    public private(set) var removeAllCallsCount = 0
    public var removeAllCalled: Bool { removeAllCallsCount > 0 }
    public var removeAllClosure: (() -> Void)?

    public func removeAll() {
        removeAllCallsCount += 1
        removeAllClosure?()
    }
}
