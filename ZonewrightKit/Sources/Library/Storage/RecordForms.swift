/// The form of value this build reads and writes for each kind of record, and the way there from
/// every older one.
package struct RecordForms: Sendable {
  /// Takes a value from one version to the next.
  package typealias Upgrade = @Sendable (JSONValue) throws -> JSONValue

  package static let current = RecordForms(upgrades: [:])

  private let upgrades: [RecordKind: [Upgrade]]

  /// The upgrades of a kind in order, the first from version 1 to 2. Its version follows from them,
  /// so that none can be raised without a way to read what is already saved.
  package init(upgrades: [RecordKind: [Upgrade]]) {
    self.upgrades = upgrades
  }

  func version(of kind: RecordKind) -> Int {
    1 + (upgrades[kind]?.count ?? 0)
  }

  /// Nil when this build does not know the kind or the version.
  func kind(of record: Record) -> RecordKind? {
    RecordKind(rawValue: record.kind).flatMap { kind in
      (1...version(of: kind)).contains(record.version) ? kind : nil
    }
  }

  /// Whether a newer build wrote a kind this one knows, so this one cannot tell what it says.
  func isNewer(_ record: Record) -> Bool {
    RecordKind(rawValue: record.kind).map { record.version > version(of: $0) } == true
  }

  /// What the record holds, in the form of this build. Nil for a delete marker, and when it cannot
  /// be brought to that form.
  func value(of record: Record) -> JSONValue? {
    guard let kind = kind(of: record), !record.deleted, let value = record.value else {
      return nil
    }
    let steps = (upgrades[kind] ?? []).dropFirst(record.version - 1)
    return try? steps.reduce(value) { value, upgrade in try upgrade(value) }
  }
}
