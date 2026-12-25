import SwiftUI
import ZoneModel

extension EditorModel {
  /// `start` and `location` are measured from the canvas's top-left corner.
  func dragChanged(from start: CGPoint, to location: CGPoint, on canvas: CGSize) {
    guard canvas.width > 0, canvas.height > 0 else { return }
    let origin = ScreenPoint(x: start.x, y: start.y)
    // A press that macOS took away leaves its drag behind, which the next one must not go on with.
    if drag?.start != origin { beginDrag(at: origin, on: canvas) }
    guard var drag, canEdit else { return }
    drag.move(to: ScreenPoint(x: location.x, y: location.y), rules: rules)
    if drag.grab == nil, let drawn = drag.zone { selection = drawn }
    self.drag = drag
  }

  func dragEnded() {
    guard let ended = drag else { return }
    drag = nil
    change { ended.applied(to: $0) }
  }

  private func beginDrag(at start: ScreenPoint, on canvas: CGSize) {
    guard
      let area = try? ScreenRect(x: 0, y: 0, width: canvas.width, height: canvas.height)
    else { return }
    let begun = ZoneDrag(at: start, on: area, of: layout, selected: selection)
    selection = begun.zone
    drag = begun
  }

  func cancelDrag() {
    drag?.cancel()
  }
}
