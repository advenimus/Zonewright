import DesktopKit
import ZoneModel

/// What the last fill of a layout did, so that one Restore Last can take it all back.
struct FillRun {
  var steps: [WindowID: FillStep] = [:]
  /// The focused window as the fill found it, whether or not the fill could move it.
  var focused: Window?
}

/// What the last fill did to one window.
struct FillStep {
  let before: ScreenRect
  let asked: ScreenRect
  /// Whether it had no earlier frame to go back to before the fill.
  let wasFree: Bool
}
