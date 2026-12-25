import DesktopKit
import ZoneModel

/// What the Arranger keeps to follow drags of windows, apart from the drag itself.
struct DragWatch {
  var input: InputEvents?
  /// Reads `input` for as long as Zonewright may move windows.
  var events: Task<Void, Never>?
  /// Looks at the window once the pointer has come to rest.
  var rest: Task<Void, Never>?
  /// Waits for the pointer to have rested at an edge of a display.
  var edgeRest: Task<Void, Never>?
  /// Ends a press in another app should its release never come. Grabs end by themselves.
  var lostRelease: Task<Void, Never>?
  /// When Zonewright last heard of a press ending.
  var pressEnded: ContinuousClock.Instant?
  /// What was still to be done to the window the current drag picked up.
  var interruptedDrop: WindowDrag?
  /// Grabbed windows whose apps have yet to answer.
  var carries: [WindowID: WindowCarry] = [:]
  var pendingDrops: [WindowID: PendingDrop] = [:]
}
