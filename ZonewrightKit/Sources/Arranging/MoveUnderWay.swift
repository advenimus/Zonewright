import Foundation
import ZoneModel

/// A window's move that was asked for and is not confirmed yet.
struct MoveUnderWay {
  /// Tells it from a later move of the same window.
  let id: UUID
  /// Where the window was asked to go.
  var place: AskedPlace
  /// Whether an earlier request may have moved the window already, even if this one fails.
  var hasForerunner: Bool
  /// Whether it was sent elsewhere after all, which for a move into place is where it came from.
  var isCorrected = false
}

/// What a move is for, which decides what is remembered of it.
enum MovePurpose {
  case placing
  /// Changes only the size, so a window that keeps its own is still in the zone it was in.
  case resizing
  /// Gives the window its free frame back.
  case restoring
}
