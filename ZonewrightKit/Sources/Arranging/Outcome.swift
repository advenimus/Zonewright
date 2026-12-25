import DesktopKit
import ZoneModel

/// What came of a command.
public enum Outcome: Hashable, Sendable {
  case done
  /// The windows that took a different rectangle, with the one each took.
  case adjusted([Placement])
  case refused(Reason)
  /// The apps whose windows Zonewright may not control. Empty when it needs access to all apps.
  case needsAccess([AppID])
  case nothingToDo(Reason)

  /// A later command, or whoever asked, made this one moot, which is nothing to tell the person.
  public var wasTakenOver: Bool {
    self == .nothingToDo(.superseded) || self == .nothingToDo(.cancelled)
  }
}

public enum Reason: Hashable, Sendable {
  case noFocusedWindow
  case noSuchZone
  /// The window is already in the last zone in that direction.
  case noZoneThatWay
  /// The window is in one zone at most, or all its zones reach that side.
  case noZoneToGiveUp
  case notInZone
  case noSuchLayout
  case noSuchDisplay
  case noSuchProfile
  case noSuchSpace
  /// The display shows a full-screen window, whose Space has no layout.
  case fullScreenSpace
  /// There is no other display to move the window to.
  case noOtherDisplay
  case noSuchScene
  /// There is no window to keep in a scene, fill a layout with or gather, or none of a scene's windows
  /// is open.
  case noWindows
  case noName
  /// An app of a scene is not installed or would not start.
  case appNotOpened
  /// No other window shares its zone.
  case noOtherWindow
  case windowGone
  case windowRefused
  /// The choice could not be written, so it was not taken on.
  case notSaved
  /// A later command gave the window another place before this one was confirmed.
  case superseded
  /// The window is where the person put it, so there is no earlier frame to go back to.
  case noFreeFrame
  /// Every snapped window has the size of its zone.
  case noResizedWindow
  /// Whoever asked for it no longer wants it.
  case cancelled
}
