import DesktopKit
import ZoneModel

extension Arranger {
  func stepFocusedWindow(_ direction: Direction) async -> Outcome {
    await moveFocusedWindowByZones(or: .noZoneThatWay) { $0.step(direction, from: $1) }
  }

  func expandFocusedWindow(_ direction: Direction) async -> Outcome {
    await moveFocusedWindowByZones(or: .noZoneThatWay) { $0.expand(direction, from: $1) }
  }

  func shrinkFocusedWindow(_ direction: Direction) async -> Outcome {
    await moveFocusedWindowByZones(or: .noZoneToGiveUp) { $0.shrink(direction, from: $1) }
  }

  /// Places the focused window where `target` says, given the zones of the display it is on and the
  /// frame that tells which of them it is in. When it has no answer, `reason` says why.
  private func moveFocusedWindowByZones(
    or reason: Reason, to target: (ZonedArea, ScreenRect) -> ScreenRect?
  ) async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      guard let display = snapshot.displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard !display.isFullScreen else { return .nothingToDo(.fullScreenSpace) }
      let area = zonedArea(of: display)
      guard let frame = target(area, zoneFrame(of: window, in: area)) else {
        return .nothingToDo(reason)
      }
      let results = await place([(window, frame)])
      return outcome(of: results[0], for: window.id)
    }
  }
}
