import Foundation

/// What iCloud lets one app store for a person.
enum CloudLimits {
  static let keys = 1024
  /// Of all values together. Keys do not count.
  static let bytes = 1_000_000
  static let bytesOfKey = 128
}

/// How much of that is taken.
struct CloudUsage {
  private var sizes: [String: Int]
  private(set) var bytes: Int
  var keys: Int { sizes.count }

  init(_ entries: [String: Data]) {
    sizes = entries.mapValues(\.count)
    bytes = sizes.values.reduce(0, +)
  }

  /// What has run out when iCloud itself says that something has, but not what.
  var likelyLimit: StorageLimit { keys < CloudLimits.keys ? .size : .items }

  func makesRoom(_ size: Int, for key: String) -> Bool {
    size < (sizes[key] ?? 0)
  }

  /// Counts a value in, or returns why there is no room for it. One that takes less than before
  /// always has room.
  mutating func add(_ size: Int, for key: String) -> StorageLimit? {
    let before = sizes[key]
    let after = bytes - (before ?? 0) + size
    guard keys < CloudLimits.keys || before != nil else { return .items }
    guard after <= CloudLimits.bytes || size <= before ?? 0 else { return .size }
    sizes[key] = size
    bytes = after
    return nil
  }

  mutating func remove(_ key: String) {
    bytes -= sizes.removeValue(forKey: key) ?? 0
  }

  func isLess(than other: CloudUsage) -> Bool {
    keys < other.keys || bytes < other.bytes
  }
}
