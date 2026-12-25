import DesktopKit
import ZoneModel

/// What the Arranger knows of the pointer and the dividers it may rest on.
struct DividerWatch {
  var pointerMoves: Task<Void, Never>?
  var rest: Task<Void, Never>?
  var pointer: ScreenPoint?
  /// The divider whose handle is shown.
  var found: FoundDivider?
  /// Where handles may be, to tell without asking macOS whether the pointer is near one. That leaves
  /// in lines between two displays, and those of windows that have since been moved or minimized,
  /// which `found` never is. Nil when windows were placed since this was worked out.
  var possibleHandles: [ScreenRect]?
  var drag: DividerDrag?
  /// Ends the drag should its release never come.
  var lostRelease: Task<Void, Never>?
  /// Tells the work on the windows that the pointer or a window has moved on.
  var news: AsyncStream<Void>.Continuation?
}
