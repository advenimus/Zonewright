import DesktopKit
import ZoneModel

extension Arranger {
  func moveFocusedWindow(toDisplay target: DisplayTarget) async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      guard let source = snapshot.displays.display(holding: window.frame),
        let destination = snapshot.displays.display(target, from: source)
      else { return .nothingToDo(.noSuchDisplay) }
      guard destination.id != source.id else { return .nothingToDo(.noOtherDisplay) }
      let area = zonedArea(of: source)
      let frame = area.frame(
        for: window.frame, foundBy: zoneFrame(of: window, in: area),
        movingTo: zonedArea(of: destination))
      let results = await place([(window, frame)])
      return outcome(of: results[0], for: window.id)
    }
  }
}

extension [Display] {
  /// Nil when the named display is not connected.
  fileprivate func display(_ target: DisplayTarget, from source: Display) -> Display? {
    switch target {
    case .previous: neighbour(of: source, by: -1)
    case .next: neighbour(of: source, by: 1)
    case .display(let id): first { $0.id == id }
    }
  }

  private func neighbour(of source: Display, by offset: Int) -> Display? {
    let ordered = leftToRight
    return ordered.firstIndex { $0.id == source.id }.map {
      ordered[($0 + offset + ordered.count) % ordered.count]
    }
  }
}
