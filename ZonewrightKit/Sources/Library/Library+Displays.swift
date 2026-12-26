import Foundation
import ZoneModel

extension Library {
  /// The one assigned to the display, or else the first.
  public func layout(for display: DisplayID) -> Layout {
    layouts.layout(for: display, using: assignments)
  }

  /// Whether the layout assigned to the display is no longer there. The assignment stays, inactive.
  /// A read-only library may hold it in a form this build cannot show, so none is called lost there.
  public func hasLostLayout(for display: DisplayID) -> Bool {
    guard !isReadOnly, let id = assignments[display.rawValue] else { return false }
    return layouts.assignedLayout(id) == nil
  }

  public func assign(_ id: LayoutID, to display: DisplayID) throws(LibraryError) {
    try assign(id, to: display, clearing: nil)
  }

  package func assign(
    _ id: LayoutID, to display: DisplayID, clearing space: SpaceID?
  ) throws(LibraryError) {
    try changeDisplayChoice { saved, stamp, records throws(LibraryError) in
      guard visibleLayouts(in: records).contains(where: { $0.id == id }) else {
        throw .noSuchLayout
      }
      if let space { try saved.assign(nil, to: space, on: display, stamp) }
      var (profile, value) = saved.activeProfile
      let layout = id.rawValue.uuidString
      guard value.layouts[display.rawValue] != layout else { return }
      value.layouts[display.rawValue] = layout
      try saved.put(value, for: profile.id, stamp)
    }
  }
}

extension [Layout] {
  func layout(for display: DisplayID, using assignments: [String: String]) -> Layout {
    assignedLayout(assignments[display.rawValue]) ?? self[0]
  }

  fileprivate func assignedLayout(_ choice: String?) -> Layout? {
    guard let id = choice.flatMap(UUID.init(uuidString:)) else { return nil }
    return first { $0.id.rawValue == id }
  }
}
