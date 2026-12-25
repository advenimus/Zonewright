import Arranging
import Observation
import ZoneModel

/// What the handle of a divider draws.
@MainActor
@Observable
final class DividerPicture {
  private(set) var axis = DividerAxis.vertical
  private(set) var isDragged = false

  /// Observers hear only of real changes, so moving the line does not redraw it.
  func update(from handle: DividerHandle) {
    if axis != handle.axis { axis = handle.axis }
    if isDragged != handle.isDragged { isDragged = handle.isDragged }
  }
}
