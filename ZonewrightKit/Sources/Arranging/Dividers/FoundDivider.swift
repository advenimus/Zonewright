import DesktopKit
import ZoneModel

/// A divider under the pointer, with the windows as they were when it was found.
struct FoundDivider {
  let divider: Divider<WindowID>
  /// Those at the line, front to back.
  let windows: [Window]
  /// The other windows snapped on the same display, which must not be covered.
  let others: [ScreenRect]
  let displays: [Display]
  let handle: ScreenRect

  /// `slots` are the rectangles snapped windows were given. Those on two displays never share a
  /// divider, as moving it would push one of them over the edge of its display.
  init?(at point: ScreenPoint, among slots: [WindowID: ScreenRect], in snapshot: DesktopSnapshot) {
    let slotsByDisplay = Dictionary(grouping: slots) { slot in
      snapshot.displays.display(holding: slot.value)?.id
    }
    for slots in slotsByDisplay.values {
      let slots = Dictionary(uniqueKeysWithValues: slots.map { ($0.key, $0.value) })
      if let found = Self(at: point, amongNeighbours: slots, in: snapshot) {
        self = found
        return
      }
    }
    return nil
  }

  private init?(
    at point: ScreenPoint, amongNeighbours slots: [WindowID: ScreenRect],
    in snapshot: DesktopSnapshot
  ) {
    for divider in Divider.all(among: slots) {
      let handle = divider.handle(
        at: point, thickness: DividerHandle.thickness,
        frontToBack: snapshot.windows.map(\.id),
        covers: divider.covers(among: snapshot.windows))
      guard let handle else { continue }
      self.divider = divider
      windows = snapshot.windows.filter { divider.has($0.id) }
      others = slots.filter { !divider.has($0.key) }.map(\.value)
      displays = snapshot.displays
      self.handle = handle
      return
    }
    return nil
  }
}

extension Divider<WindowID> {
  func has(_ window: WindowID) -> Bool {
    before[window] != nil || after[window] != nil
  }

  /// The windows in front of some window at the line that shows. `windows` are front to back.
  fileprivate func covers(among windows: [Window]) -> [ScreenRect] {
    let showing = showing(before, among: windows).union(showing(after, among: windows))
    guard let last = windows.lastIndex(where: { showing.contains($0.id) }) else { return [] }
    return windows[..<last].filter { !has($0.id) }.map(\.frame)
  }

  /// Leaves out windows of one side that lie behind others of that side, as in a zone with several.
  private func showing(
    _ side: [WindowID: ScreenRect], among windows: [Window]
  ) -> Set<WindowID> {
    windows.reduce(into: []) { showing, window in
      guard let slot = side[window.id] else { return }
      let isBehind = showing.contains { side[$0].map { $0.overlap(with: slot) > 0 } ?? false }
      if !isBehind { showing.insert(window.id) }
    }
  }
}
