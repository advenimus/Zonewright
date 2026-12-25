import Foundation

/// The bytes of a library file: the version of its schema and its records.
enum RecordFormat {
  static let schema = 1

  enum Content {
    case current(RecordList)
    /// Written by a newer build, as a whole or in part. Holds what of it looks like records.
    case newer(RecordList)
    case damaged
  }

  static func content(of data: Data, in forms: RecordForms) -> Content {
    guard case .object(let fields)? = try? JSONDecoder().decode(JSONValue.self, from: data),
      case .integer(let written)? = fields["schema"]
    else { return .damaged }
    var records: RecordList?
    if case .array(let entries)? = fields["records"] {
      records = RecordList(entries: entries, forms: forms)
    }
    if written > schema || records?.holdsNewerRecords == true {
      return .newer(records ?? RecordList(forms: forms))
    }
    guard written == schema, let records else { return .damaged }
    return .current(records)
  }

  static func data(for records: RecordList) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    return try encoder.encode(
      JSONValue.object(["schema": .integer(schema), "records": .array(records.entries)]))
  }
}
