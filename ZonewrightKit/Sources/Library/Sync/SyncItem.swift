import CryptoKit
import Foundation

/// A record this build can read, with all that was written of it, so that nothing gets lost on the way.
struct SyncItem {
  let kind: RecordKind
  let record: Record
  let json: JSONValue

  /// Nil when this build cannot tell what it says, as when a newer one wrote it.
  init?(_ json: JSONValue, forms: RecordForms) {
    guard let record = Record(json), let kind = forms.kind(of: record),
      record.deleted || forms.value(of: record).map(kind.reads) == true
    else { return nil }
    self.kind = kind
    self.record = record
    self.json = json
  }

  /// What iCloud has under a key. Nil also when it belongs under another.
  init?(_ data: Data, for key: String, forms: RecordForms) {
    guard let json = try? JSONDecoder().decode(JSONValue.self, from: data) else { return nil }
    self.init(json, forms: forms)
    guard self.key == key else { return nil }
  }

  /// iCloud has no room for the longest app identifiers in a key, so a digest stands in for those.
  var key: String {
    let plain = "\(record.kind)/\(record.id)"
    guard plain.utf8.count > CloudLimits.bytesOfKey else { return plain }
    let digest = SHA256.hash(data: Data(record.id.utf8))
    return "\(record.kind)#" + digest.map { String(format: "%02x", $0) }.joined()
  }

  /// Always the same bytes for the same record.
  func data() throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return try encoder.encode(json)
  }

  /// Every Mac has to pick the same one of two, so when the dates are the same the rest decides. A
  /// Mac that was set up from another has its device id too.
  func isNewer(than other: SyncItem) throws -> Bool {
    let (mine, its) = (record, other.record)
    if (mine.modified, mine.device) != (its.modified, its.device) {
      return (mine.modified, mine.device) > (its.modified, its.device)
    }
    return try other.data().lexicographicallyPrecedes(data())
  }

  /// Deletes make room, so they are sent before the rest, and then what was changed last.
  static func goesFirst(_ one: SyncItem, _ other: SyncItem) -> Bool {
    if one.record.deleted != other.record.deleted { return one.record.deleted }
    return one.record.modified > other.record.modified
  }

  /// iCloud keeps no order. What is new here goes to the end of the library, so the oldest goes first.
  static func isOlder(_ one: SyncItem, _ other: SyncItem) -> Bool {
    (one.record.modified, one.key) < (other.record.modified, other.key)
  }

  func isDeleteMarker(before limit: Date) -> Bool {
    record.deleted && record.modified < limit
  }

  /// Whether the app put it there by itself. Every Mac has these, and nobody chose them.
  var isUntouched: Bool { record.modified == Stamp.longAgo }
}
