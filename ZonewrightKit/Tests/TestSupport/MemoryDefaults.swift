import Foundation

/// User defaults that are never written to disk.
package final class MemoryDefaults: UserDefaults {
  private var values: [String: Any] = [:]

  package override func object(forKey key: String) -> Any? {
    values[key]
  }

  package override func string(forKey key: String) -> String? {
    values[key] as? String
  }

  package override func set(_ value: Any?, forKey key: String) {
    values[key] = value
  }
}
