import Arranging

/// What links and Shortcuts actions say when they could not do what was asked.
enum AutomationText {
  /// Nil when there is no failure to tell of.
  static func failure(of outcome: Outcome) -> String? {
    if outcome.wasTakenOver { return nil }
    return switch outcome {
    case .done, .adjusted: nil
    case .needsAccess(let apps) where apps.isEmpty:
      "Zonewright has no access to your windows. Allow it in System Settings, then try again."
    case .needsAccess:
      "Zonewright may not move this app's windows yet. Allow the app in System Settings, then "
        + "try again."
    case .refused(let reason), .nothingToDo(let reason): message(for: reason)
    }
  }

  private static func message(for reason: Reason) -> String {
    switch reason {
    case .noFocusedWindow: "There is no window in front to move."
    case .noSuchZone: "The layout on that display has no zone with that number."
    case .noSuchLayout: "That layout could not be found."
    case .noSuchDisplay: "That display is not connected."
    case .noSuchScene: "That scene could not be found."
    case .fullScreenSpace: "A display in full screen has no zones."
    case .noWindows: "There are no windows for this scene."
    case .appNotOpened: "An app of this scene could not be opened."
    case .windowGone: "The window closed before it could be moved."
    case .windowRefused: "A window would not move."
    case .notSaved: "The change could not be saved."
    case .superseded, .cancelled, .noZoneThatWay, .noZoneToGiveUp, .notInZone, .noSuchProfile,
      .noSuchSpace, .noOtherDisplay, .noName, .noOtherWindow, .noFreeFrame, .noResizedWindow:
      "Zonewright could not do that."
    }
  }
}
