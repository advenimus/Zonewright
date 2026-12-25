import DesktopKit
import Library
import ZoneModel

extension SceneWindow {
  /// Nil for a window a scene cannot keep: one of an app without a bundle identifier, or one in full
  /// screen. `spacing` is that of the zones it is in, or nil when it is in none.
  init?(_ window: Window, on displays: [Display], spacing: Spacing?) {
    guard let app = window.app, let display = displays.display(holding: window.frame),
      !display.isFullScreen,
      let relative = try? FractionalRect(of: window.frame, in: display.usableArea)
    else { return nil }
    self.init(
      app: app, display: display.id, usableArea: display.usableArea, relative: relative,
      absolute: window.frame, spacing: spacing)
  }

  /// Where the window goes on these displays: on its own, or else in the same relative place on the
  /// first one. One that was in zones keeps the gap and margin that `now` asks for. Nil when there is
  /// no display.
  func frame(on displays: [Display], spacing now: Spacing) -> ScreenRect? {
    let own = displays.first { $0.id == display }
    guard let area = (own ?? displays.first)?.usableArea else { return nil }
    // The absolute place is exact for as long as its display's usable area is as it was.
    if own?.usableArea == usableArea, spacing == nil || spacing == now { return absolute }
    if let spacing {
      return SpacedArea(usableArea, spacing: spacing)
        .carry(absolute, to: SpacedArea(area, spacing: now))
    }
    return relative.frame(in: area)
  }
}
