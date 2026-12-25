import Foundation
import ZoneModel

extension Library {
  /// The one assigned to the display, or else the first.
  public func layout(for display: DisplayID) -> Layout {
    assignedLayout(for: display) ?? layouts[0]
  }

  /// Whether the layout assigned to the display is no longer there. The assignment stays, inactive.
  /// A read-only library may hold it in a form this build cannot show, so none is called lost there.
  public func hasLostLayout(for display: DisplayID) -> Bool {
    !isReadOnly && assignments[display.rawValue] != nil && assignedLayout(for: display) == nil
  }

  public func assign(_ id: LayoutID, to display: DisplayID) throws(LibraryError) {
    guard layouts.contains(where: { $0.id == id }) else { throw .noSuchLayout }
    try changeDisplays { saved, stamp throws(LibraryError) in
      var (profile, value) = saved.activeProfile
      let layout = id.rawValue.uuidString
      guard value.layouts[display.rawValue] != layout else { return }
      value.layouts[display.rawValue] = layout
      try saved.put(value, for: profile.id, stamp)
    }
  }

  private func assignedLayout(for display: DisplayID) -> Layout? {
    let id = assignments[display.rawValue].flatMap(UUID.init(uuidString:))
    return layouts.first { $0.id.rawValue == id }
  }
}
