import DesktopKit
import ZoneModel

extension Arranger {
  /// Puts the windows on screen that a divider has resized back to their zones, as those are now. One that a command is
  /// still moving is left to that command.
  func resetZoneSizes() async -> Outcome {
    let snapshot = await plannedSnapshot()
    guard snapshot.access != .none else { return .needsAccess([]) }
    let moves = snapshot.windows.compactMap { window in
      snapshot.displays.display(holding: window.frame)
        .flatMap { freeFrames.zoneToReturnTo(of: window, in: zonedArea(of: $0)) }
        .map { (window: window, frame: $0) }
    }
    guard !moves.isEmpty else { return .nothingToDo(.noResizedWindow) }
    let results = await place(moves)
    return outcome(of: zip(moves, results).map { ($0.window.id, $1) })
  }
}
