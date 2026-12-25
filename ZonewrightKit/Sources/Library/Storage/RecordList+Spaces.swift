import ZoneModel

/// The layouts chosen for Spaces.
extension RecordList {
  /// Layout ids by display id, for each Space with a choice.
  var spaceLayouts: [SpaceID: [String: String]] {
    let saved = values(of: .spaceLayouts) { _, value in
      try? value.decoded(as: SpaceLayoutsValue.self).layouts
    }
    return Dictionary(uniqueKeysWithValues: saved.map { (SpaceID(rawValue: $0.id), $0.value) })
  }

  mutating func put(
    spaceLayouts layouts: [String: String], for space: SpaceID, _ stamp: Stamp
  ) throws(LibraryError) {
    if layouts.isEmpty {
      putDeleteMarker(as: .spaceLayouts, id: space.rawValue, stamp)
    } else {
      let value = SpaceLayoutsValue(layouts: layouts)
      try put(value, as: .spaceLayouts, id: space.rawValue, stamp)
    }
  }
}
