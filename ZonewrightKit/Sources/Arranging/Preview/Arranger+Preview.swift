import DesktopKit
import ZoneModel

extension Arranger {
  /// Shows a layout's zones on a display, without assigning it or moving anything. A drag takes over
  /// from it. Changes to the layout show as they are made.
  public func preview(
    _ layout: LayoutID, on display: DisplayID, for duration: Duration = .seconds(2)
  ) async -> Outcome {
    guard library.layouts.contains(where: { $0.id == layout }) else {
      return .nothingToDo(.noSuchLayout)
    }
    let displays = await desktop.snapshot().displays
    guard displays.contains(where: { $0.id == display }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    preview?.end.cancel()
    let end = Task { [weak self] in
      try? await Task.sleep(for: duration)
      guard !Task.isCancelled else { return }
      self?.endPreview()
    }
    preview = LayoutPreview(layout: layout, display: display, displays: displays, end: end)
    showDrag()
    return .done
  }

  func endPreview() {
    guard preview != nil else { return }
    preview?.end.cancel()
    preview = nil
    showDrag()
  }

  /// Every display, so that the app keeps what it has made for each, with only the previewed one
  /// showing.
  var previewOverlays: [ZoneOverlay] {
    guard let preview, let layout = library.layouts.first(where: { $0.id == preview.layout })
    else { return [] }
    return preview.displays.map { display in
      let isPreviewed = display.id == preview.display
      var overlay = ZoneOverlay(
        display: display, layout: isPreviewed ? layout : self.layout(for: display))
      overlay.isShown = isPreviewed
      return overlay
    }
  }
}
