import Foundation

extension RecordList {
  private struct Place: Hashable {
    let kind: RecordKind
    let id: String

    init(_ item: SyncItem) {
      kind = item.kind
      id = item.record.id
    }
  }

  /// Of two with one id the first counts.
  func syncItems(of kinds: Set<RecordKind>) -> [SyncItem] {
    var seen: Set<Place> = []
    return entries.compactMap { entry in
      guard let item = SyncItem(entry, forms: forms), kinds.contains(item.kind),
        seen.insert(Place(item)).inserted
      else { return nil }
      return item
    }
  }

  /// Puts in what is newer than what is here, as it was written. A delete marker from before the limit
  /// is only for what is still here.
  mutating func take(_ incoming: [SyncItem], markersSince limit: Date) throws {
    var places: [Place: Int] = [:]
    var repeated: [Int] = []
    for index in entries.indices {
      guard let item = SyncItem(entries[index], forms: forms) else { continue }
      if places[Place(item)] == nil { places[Place(item)] = index } else { repeated.append(index) }
    }
    // A second record with the id of a delete marker would show again.
    var replaced: Set<Place> = []
    for item in incoming {
      guard let index = places[Place(item)] else {
        if !item.isDeleteMarker(before: limit) { append(item.json) }
        continue
      }
      if let here = SyncItem(entries[index], forms: forms), try item.isNewer(than: here) {
        replaceEntry(at: index, with: item.json)
        replaced.insert(Place(item))
      }
    }
    removeEntries(
      at: repeated.filter { index in
        SyncItem(entries[index], forms: forms).map { replaced.contains(Place($0)) } == true
      })
  }
}
