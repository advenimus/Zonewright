import Foundation

/// When a record was changed, and on which Mac.
struct Stamp: Sendable {
  /// For what the app makes by itself, so that whatever a person does on any Mac wins over it.
  static let longAgo = Date(timeIntervalSince1970: 0)
  /// More than the millisecond that is written, as rounding could undo exactly one.
  private static let step = 0.0015

  let modified: Date
  let device: String

  /// Another Mac's clock may be ahead. What is changed here after that still has to be the newest.
  func later(than earlier: Date) -> Stamp {
    Stamp(modified: max(modified, earlier + Self.step), device: device)
  }
}

/// One entry of a library file.
struct Record: Hashable, Sendable {
  let id: String
  let kind: String
  /// The version of the value's form, not of the file.
  let version: Int
  let modified: Date
  let device: String
  let deleted: Bool
  /// Nil for a delete marker.
  let value: JSONValue?

  private static let dateForm = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

  init(id: String, kind: RecordKind, version: Int, stamp: Stamp, value: JSONValue?) {
    self.id = id
    self.kind = kind.rawValue
    self.version = version
    modified = stamp.modified
    device = stamp.device
    deleted = value == nil
    self.value = value
  }

  /// Nil when the entry is not a record.
  init?(_ json: JSONValue) {
    guard case .object(let fields) = json,
      case .string(let id)? = fields["id"],
      case .string(let kind)? = fields["kind"],
      case .integer(let version)? = fields["version"],
      case .string(let written)? = fields["modified"],
      let modified = try? Self.dateForm.parse(written),
      case .string(let device)? = fields["device"]
    else { return nil }
    self.id = id
    self.kind = kind
    self.version = version
    self.modified = modified
    self.device = device
    deleted = fields["deleted"] == .bool(true)
    value = fields["value"]
  }

  var json: JSONValue {
    var fields: [String: JSONValue] = [
      "id": .string(id), "kind": .string(kind), "version": .integer(version),
      "modified": .string(modified.formatted(Self.dateForm)), "device": .string(device),
      "deleted": .bool(deleted),
    ]
    fields["value"] = value
    return .object(fields)
  }
}
