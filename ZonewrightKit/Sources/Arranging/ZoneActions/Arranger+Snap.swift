import DesktopKit
import ZoneModel

extension Arranger {
  /// Puts a window over one or more zones of a display. `freeFrame` is the one to keep for a window
  /// that a drag has just taken out of its zone.
  func snap(
    _ id: WindowID, to zoneIDs: [ZoneID], on displayID: DisplayID,
    keeping freeFrame: ScreenRect? = nil
  ) async -> Outcome {
    await snap(id, on: displayID, keeping: freeFrame) { display in
      let zones = layout(for: display)?.zones.filter { zoneIDs.contains($0.id) }
      guard let zones, zones.count == Set(zoneIDs).count else { return nil }
      return ScreenRect(around: zones.map(spacedArea(of: display).frame))
    }
  }

  func snap(
    _ id: WindowID, to part: EdgePart, on displayID: DisplayID, keeping freeFrame: ScreenRect?
  ) async -> Outcome {
    await snap(id, on: displayID, keeping: freeFrame) { spacedArea(of: $0).frame(of: part) }
  }

  func snap(_ id: WindowID, to part: DisplayPart, on displayID: DisplayID) async -> Outcome {
    await snap(id, on: displayID, keeping: nil) { display in
      let area = spacedArea(of: display)
      return switch part {
      case .half(let side): area.part(along: side, share: 0.5)
      case .fill: area.inner
      }
    }
  }

  /// `target` returns nil for zones the display's layout does not have.
  private func snap(
    _ id: WindowID, on displayID: DisplayID, keeping freeFrame: ScreenRect?,
    to target: (Display) -> ScreenRect?
  ) async -> Outcome {
    let snapshot = await plannedSnapshot()
    guard !Task.isCancelled else { return .nothingToDo(.cancelled) }
    guard snapshot.access != .none else { return .needsAccess([]) }
    guard let window = snapshot.windows.first(where: { $0.id == id }) else {
      return .nothingToDo(.windowGone)
    }
    guard let display = snapshot.displays.first(where: { $0.id == displayID }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    guard !display.isFullScreen else { return .nothingToDo(.fullScreenSpace) }
    guard let frame = target(display) else { return .nothingToDo(.noSuchZone) }
    let results = await place(
      [(window, frame)], keeping: freeFrame.map { [id: $0] } ?? [:])
    return outcome(of: results[0], for: id)
  }
}
