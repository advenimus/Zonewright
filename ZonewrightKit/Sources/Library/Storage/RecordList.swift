import Foundation

/// The entries of one library file, in the order written. An entry this build cannot read stays as it
/// was.
struct RecordList: Sendable {
  private(set) var entries: [JSONValue]
  let forms: RecordForms

  init(entries: [JSONValue] = [], forms: RecordForms) {
    self.entries = entries
    self.forms = forms
  }

  var holdsNewerRecords: Bool {
    entries.contains { Record($0).map(forms.isNewer) == true }
  }

  /// What the records of a kind hold, delete markers left out. A record whose value cannot be read
  /// is skipped, and of two with one id the first counts.
  func values<Value>(
    of kind: RecordKind, _ read: (String, JSONValue) -> Value?
  ) -> [(id: String, value: Value)] {
    var seen: Set<String> = []
    return entries.compactMap { entry in
      guard let record = Record(entry), forms.kind(of: record) == kind,
        let value = forms.value(of: record).flatMap({ read(record.id, $0) }),
        seen.insert(record.id).inserted
      else { return nil }
      return (record.id, value)
    }
  }

  func deletedIDs(of kind: RecordKind) -> Set<String> {
    Set(
      entries.compactMap(Record.init).filter { $0.deleted && forms.kind(of: $0) == kind }.map(\.id))
  }

  mutating func put(
    _ value: some Encodable, as kind: RecordKind, id: String, _ stamp: Stamp
  ) throws(LibraryError) {
    let json: JSONValue
    do {
      json = try JSONValue(encoding: value)
    } catch {
      throw .saveFailed
    }
    replace(with: json, as: kind, id: id, stamp)
  }

  mutating func putDeleteMarker(as kind: RecordKind, id: String, _ stamp: Stamp) {
    replace(with: nil, as: kind, id: id, stamp)
  }

  /// Takes the place of the record with the same kind and id, or goes to the end. One this build
  /// cannot read is not known to say the same, so it stays.
  private mutating func replace(
    with value: JSONValue?, as kind: RecordKind, id: String, _ stamp: Stamp
  ) {
    let places = entries.indices.filter { index in
      Record(entries[index]).map { $0.id == id && isRead($0, as: kind) } == true
    }
    let replaced = places.compactMap { Record(entries[$0])?.modified }.max()
    let record = Record(
      id: id, kind: kind, version: forms.version(of: kind),
      stamp: replaced.map(stamp.later(than:)) ?? stamp, value: value)
    guard let first = places.first else { return entries.append(record.json) }
    entries[first] = record.json
    for index in places.dropFirst().reversed() { entries.remove(at: index) }
  }

  mutating func append(_ entry: JSONValue) {
    entries.append(entry)
  }

  mutating func replaceEntry(at index: Int, with entry: JSONValue) {
    entries[index] = entry
  }

  mutating func removeEntries(at places: [Int]) {
    for index in places.sorted().reversed() { entries.remove(at: index) }
  }

  private func isRead(_ record: Record, as kind: RecordKind) -> Bool {
    guard forms.kind(of: record) == kind else { return false }
    return record.deleted || forms.value(of: record).map(kind.reads) == true
  }

  mutating func removeDeleteMarkers(before limit: Date) {
    entries.removeAll { entry in
      guard let record = Record(entry), forms.kind(of: record) != nil else { return false }
      return record.deleted && record.modified < limit
    }
  }
}
