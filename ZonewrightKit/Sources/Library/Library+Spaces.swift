import Foundation
import ZoneModel

extension Library {
  /// The layout chosen for a Space on a display, which goes before the display's own. Nil when none
  /// was chosen or it is no longer there.
  public func ownLayout(of space: SpaceID, on display: DisplayID) -> Layout? {
    let id = spaceLayouts[space]?[display.rawValue].flatMap(UUID.init(uuidString:))
    return layouts.first { $0.id.rawValue == id }
  }

  /// Each Space that this layout was chosen for, with the displays it was chosen on. Some may not be
  /// there now.
  public func displaysBySpace(choosing layout: LayoutID) -> [SpaceID: Set<DisplayID>] {
    spaceLayouts.compactMapValues { chosen in
      let displays = chosen.filter { UUID(uuidString: $0.value) == layout.rawValue }.keys
      return displays.isEmpty ? nil : Set(displays.map { DisplayID(rawValue: $0) })
    }
  }

  /// Whether the layout chosen for the Space is no longer there. The choice stays, inactive. As for
  /// a display, none is called lost in a read-only library.
  public func hasLostLayout(of space: SpaceID, on display: DisplayID) -> Bool {
    !isReadOnly && spaceLayouts[space]?[display.rawValue] != nil
      && ownLayout(of: space, on: display) == nil
  }

  /// With no layout, the Space goes back to that of the display. The choice holds in every profile.
  public func assign(
    _ id: LayoutID?, to space: SpaceID, on display: DisplayID
  ) throws(LibraryError) {
    if let id, !layouts.contains(where: { $0.id == id }) { throw .noSuchLayout }
    try changeDisplays { saved, stamp throws(LibraryError) in
      var chosen = saved.spaceLayouts[space] ?? [:]
      let layout = id?.rawValue.uuidString
      guard chosen[display.rawValue] != layout else { return }
      chosen[display.rawValue] = layout
      try saved.put(spaceLayouts: chosen, for: space, stamp)
    }
  }
}
