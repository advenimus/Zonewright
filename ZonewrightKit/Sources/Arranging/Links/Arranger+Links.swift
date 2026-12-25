import DesktopKit
import Library
import ZoneModel

/// What came of a link.
public enum LinkResult: Hashable, Sendable {
  case ran(Outcome)
  /// The layout to offer, or why the link holds none. Nothing has been added.
  case layout(Result<Layout, LayoutLinkError>)
  /// A link to run something, which cannot be used.
  case unusable
  /// Link actions are off, and nobody has been told yet how to turn them on.
  case actionsOff
  /// Nothing was done, and there is nothing to say.
  case ignored
}

extension Arranger {
  public func follow(_ link: String) async -> LinkResult {
    switch AppLink(link) {
    case .addLayout(let layout): .layout(.success(layout))
    case .refused(.layout(let error)): .layout(.failure(error))
    case .refused(.notKnown): .ignored
    case .run(let action): await followActionLink(action)
    case .refused(.badAction), .refused(.actionTooLong): await followActionLink(nil)
    }
  }

  private func followActionLink(_ action: LinkAction?) async -> LinkResult {
    // Opening a link can bring Zonewright forward, and the action is for the window that was there.
    guard runsLinkActions, let action else {
      await desktop.handBackFront()
      if runsLinkActions { return .unusable }
      defer { hasSaidLinkActionsAreOff = true }
      return hasSaidLinkActionsAreOff ? .ignored : .actionsOff
    }
    // The turn is taken before anything is waited for, so links run in the order they were opened.
    let outcome = await turns.take {
      await self.desktop.handBackFront()
      return await self.runInTurn(action)
    }
    return .ran(outcome)
  }

  /// Looks the names up in the turn, so it finds things as the links before it left them.
  private func runInTurn(_ action: LinkAction) async -> Outcome {
    switch action {
    case .moveToZone(let number, let name):
      return await onDisplay(named: name) { .moveToZone(number, $0) }
    case .switchLayout(let layout, let name):
      guard let layout = library.layouts.first(named: layout, by: \.name) else {
        return .nothingToDo(.noSuchLayout)
      }
      return await onDisplay(named: name) { .switching(to: layout.id, on: $0) }
    case .runScene(let name):
      guard let scene = library.scenes.first(named: name, by: \.name) else {
        return .nothingToDo(.noSuchScene)
      }
      return await run(.restoreScene(scene.id))
    }
  }

  /// Runs the command for the display of that name or number, or with none named.
  private func onDisplay(
    named name: String?, _ command: (DisplayID?) -> Command
  ) async -> Outcome {
    guard let name else { return await run(command(nil)) }
    let displays = await desktop.snapshot().displays.leftToRight
    let numbered = Int(name).flatMap { number in
      number >= 1 && number <= displays.count ? displays[number - 1] : nil
    }
    guard let display = displays.first(named: name, by: \.name) ?? numbered else {
      return .nothingToDo(.noSuchDisplay)
    }
    return await run(command(display.id))
  }
}

extension Command {
  /// Switches to a layout on the named display, or where the window in front is.
  public static func switching(to layout: LayoutID, on display: DisplayID?) -> Command {
    display.map { .showLayout(layout, $0) } ?? .switchLayout(layout, nil)
  }
}

extension Sequence {
  /// The first with exactly this name, or else the first that differs only in the case of letters.
  fileprivate func first(named name: String, by nameOf: (Element) -> String) -> Element? {
    first { nameOf($0) == name }
      ?? first { nameOf($0).caseInsensitiveCompare(name) == .orderedSame }
  }
}
