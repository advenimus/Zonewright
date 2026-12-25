import DesktopKit
import ZoneModel

extension Arranger {
  /// Unlike other commands, this waits for the ones before it to be confirmed. A window that was only
  /// asked to move may yet fail to, and then its zone is not free to be taken or gone back to.
  func swapFocusedWindow(_ direction: Direction) async -> Outcome {
    guard await waitUntilNothingIsUnderWay() else { return .nothingToDo(.cancelled) }
    return await actOnFocusedWindow { window, snapshot in
      guard let display = snapshot.displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard !display.isFullScreen else { return .nothingToDo(.fullScreenSpace) }
      let others = snapshot.windows(on: display).filter { $0.id != window.id }
      let area = zonedArea(of: display)
      let trade = area.trade(
        direction, from: zoneFrame(of: window, in: area),
        with: others.map { zoneFrame(of: $0, in: area) })
      guard let trade else { return .nothingToDo(.noZoneThatWay) }
      var moves = [(window: window, frame: trade.destination)]
      if let partner = trade.partner { moves.append((others[partner.index], partner.destination)) }
      return await swap(moves)
    }
  }

  /// When one of two windows cannot be moved, the other goes back, so they never end up in one zone.
  private func swap(_ moves: [(window: Window, frame: ScreenRect)]) async -> Outcome {
    let homes = moves.map { window, _ in
      Placement(window: window.id, frame: freeFrames.room(of: window) ?? window.frame)
    }
    let results = await place(moves) { results in
      guard results.contains(where: \.keepsItsPlace) else { return [] }
      return zip(homes, results).filter { !$1.keepsItsPlace && $1 != .gone }.map(\.0)
    }
    return outcome(of: zip(moves, results).map { ($0.window.id, $1) })
  }
}
