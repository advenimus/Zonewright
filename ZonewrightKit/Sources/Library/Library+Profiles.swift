import Foundation
import ZoneModel

extension Library {
  /// Those connected when the displays last settled. Nil before the first time.
  package var settledDisplays: Set<DisplayID>? {
    displayFile.records.settledDisplays
  }

  /// A failure is only logged: the next start then takes the displays for new ones.
  package func noteSettledDisplays(_ displays: Set<DisplayID>) {
    do {
      try changeDisplays { saved, stamp throws(LibraryError) in
        guard saved.settledDisplays != displays else { return }
        try saved.putSettledDisplays(displays, stamp)
      }
    } catch {
      Log.library.error("The connected displays could not be noted: \(error, privacy: .public)")
    }
  }

  /// Adds a profile for these displays. It begins with the layouts they use now, or with none, so
  /// that each uses the first. It does not become the active one.
  @discardableResult
  public func addProfile(
    named name: String, for displays: Set<DisplayID>, copyingLayoutsInUse: Bool
  ) throws(LibraryError) -> ProfileID {
    let name = name.asName
    guard !name.isEmpty else { throw .emptyName }
    let id = ProfileID(rawValue: UUID().uuidString)
    try changeDisplayChoice { saved, stamp, records throws(LibraryError) in
      var value = ProfileValue(name: name, displays: displays.map(\.rawValue).sorted())
      if copyingLayoutsInUse {
        let available = visibleLayouts(in: records)
        let current = saved.activeProfile.value.layouts
        for display in displays {
          value.layouts[display.rawValue] =
            available.layout(for: display, using: current).id.rawValue.uuidString
        }
      }
      try saved.keepBuiltInProfile(stamp)
      try saved.put(value, for: id, stamp)
    }
    return id
  }

  public func activate(_ id: ProfileID) throws(LibraryError) {
    _ = try activateIfNeeded(id)
  }

  package func activateIfNeeded(_ id: ProfileID) throws(LibraryError) -> Bool {
    try changeDisplayChoice { saved, stamp, _ throws(LibraryError) in
      guard id != saved.activeProfile.profile.id else { return false }
      _ = try saved.value(of: id)
      try saved.putActive(id, stamp)
      return true
    }
  }

  public func renameProfile(_ id: ProfileID, to name: String) throws(LibraryError) {
    let name = name.asName
    try changeDisplays { saved, stamp throws(LibraryError) in
      var value = try saved.value(of: id)
      guard !name.isEmpty else { throw .emptyName }
      value.name = name
      try saved.put(value, for: id, stamp)
    }
  }

  public func deleteProfile(_ id: ProfileID) throws(LibraryError) {
    try changeDisplays { saved, stamp throws(LibraryError) in
      _ = try saved.value(of: id)
      guard saved.profiles.count > 1 else { throw .lastProfile }
      saved.putDeleteMarker(for: id, stamp)
      if saved.profileScenes[id.rawValue] != nil {
        try saved.put(scene: nil, for: id, stamp)
      }
    }
  }
}
