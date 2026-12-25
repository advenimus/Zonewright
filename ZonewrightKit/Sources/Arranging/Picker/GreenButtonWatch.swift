import ZoneModel

/// What the Arranger keeps to tell when the pointer rests on a green button.
struct GreenButtonWatch {
  var pointerMoves: Task<Void, Never>?
  /// Asks for a green button once the pointer has stayed where it is.
  var rest: Task<Void, Never>?
  /// Where the pointer was when `rest` was last begun, until `rest` has asked.
  var restingAt: ScreenPoint?
  var pointer: ScreenPoint?
  /// Where the button was last pressed, until the pointer has moved away from there.
  var pressedAt: ScreenPoint?
  /// Checks that what the shown picker is for is still as it was.
  var look: Task<Void, Never>?
}
