import DesktopKit
import ZoneModel

extension Arranger {
  /// Gives focus to the next or previous window in the same zones as the focused one. They are taken
  /// in the order of their numbers, as focus changes which one is in front.
  func cycleWindows(_ direction: Direction) async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      guard let display = snapshot.displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard !display.isFullScreen else { return .nothingToDo(.fullScreenSpace) }
      let area = zonedArea(of: display)
      let frame = zoneFrame(of: window, in: area)
      let sharing = snapshot.windows(on: display)
        .filter { area.areTogether(zoneFrame(of: $0, in: area), frame) }
        .sorted { $0.id.rawValue < $1.id.rawValue }
      guard let index = sharing.firstIndex(where: { $0.id == window.id }) else {
        return .nothingToDo(.notInZone)
      }
      guard sharing.count > 1 else { return .nothingToDo(.noOtherWindow) }
      let next = sharing[(index + direction.offset + sharing.count) % sharing.count]
      return outcome(of: await desktop.focus(next.id), for: next.id)
    }
  }

  private func outcome(of result: FocusResult, for window: WindowID) -> Outcome {
    switch result {
    case .focused: .done
    case .refused: .refused(.windowRefused)
    case .needsAccess(let app): askForAccess(to: app, of: window)
    case .gone: .nothingToDo(.windowGone)
    }
  }
}

extension Direction {
  /// Right and down go on to the next one, left and up go back.
  fileprivate var offset: Int {
    switch self {
    case .right, .down: 1
    case .left, .up: -1
    }
  }
}
