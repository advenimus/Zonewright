import ZoneModel

/// The display profiles, and the one in use.
extension RecordList {
  private static let activeID = "active"
  private static let settledID = "settled"
  private static let defaultName = "Default"

  /// The built-in one first, then the others in the order they were made. A list without any has the
  /// built-in one.
  var profiles: [(profile: DisplayProfile, value: ProfileValue)] {
    var saved = values(of: .displayProfile) { _, value in
      try? value.decoded(as: ProfileValue.self)
    }
    if saved.isEmpty { saved = [(ProfileID.default.rawValue, ProfileValue())] }
    let isBuiltIn = { (id: String) in id == ProfileID.default.rawValue }
    let ordered = saved.filter { isBuiltIn($0.id) } + saved.filter { !isBuiltIn($0.id) }
    return ordered.map { id, value in
      let profile = DisplayProfile(
        id: ProfileID(rawValue: id), name: value.name ?? Self.defaultName,
        displays: Set((value.displays ?? []).map(DisplayID.init(rawValue:))))
      return (profile, value)
    }
  }

  func value(of id: ProfileID) throws(LibraryError) -> ProfileValue {
    guard let found = profiles.first(where: { $0.profile.id == id }) else {
      throw .noSuchProfile
    }
    return found.value
  }

  /// The one last made active, or the first when that is no longer there.
  var activeProfile: (profile: DisplayProfile, value: ProfileValue) {
    let profiles = profiles
    let saved = values(of: .activeProfile) { id, value in
      id == Self.activeID ? try? value.decoded(as: ActiveProfileValue.self).id : nil
    }.first?.value
    return profiles.first { $0.profile.id.rawValue == saved } ?? profiles[0]
  }

  var settledDisplays: Set<DisplayID>? {
    let saved = values(of: .settledDisplays) { id, value in
      id == Self.settledID ? try? value.decoded(as: SettledDisplaysValue.self).displays : nil
    }.first?.value
    return saved.map { Set($0.map(DisplayID.init(rawValue:))) }
  }

  mutating func putSettledDisplays(
    _ displays: Set<DisplayID>, _ stamp: Stamp
  ) throws(LibraryError) {
    let value = SettledDisplaysValue(displays: displays.map(\.rawValue).sorted())
    try put(value, as: .settledDisplays, id: Self.settledID, stamp)
  }

  mutating func put(
    _ value: ProfileValue, for id: ProfileID, _ stamp: Stamp
  ) throws(LibraryError) {
    try put(value, as: .displayProfile, id: id.rawValue, stamp)
  }

  /// Writes the built-in profile when the list has none, so that it stays beside one that is added.
  mutating func keepBuiltInProfile(_ stamp: Stamp) throws(LibraryError) {
    guard values(of: .displayProfile, { _, value in value }).isEmpty else { return }
    try put(ProfileValue(), for: .default, stamp)
  }

  mutating func putActive(_ id: ProfileID, _ stamp: Stamp) throws(LibraryError) {
    try put(
      ActiveProfileValue(id: id.rawValue), as: .activeProfile, id: Self.activeID, stamp)
  }

  mutating func putDeleteMarker(for id: ProfileID, _ stamp: Stamp) {
    putDeleteMarker(as: .displayProfile, id: id.rawValue, stamp)
  }
}
