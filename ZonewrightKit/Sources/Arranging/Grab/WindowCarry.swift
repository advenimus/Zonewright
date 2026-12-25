import ZoneModel

/// Moves of a grabbed window. Its app is asked for one at a time, so what it is asked next is always
/// where the pointer is by then.
struct WindowCarry {
  /// Where to go next, or nil when the window has been asked for all there is.
  var next: ScreenPoint?
  let task: Task<Void, Never>
}
