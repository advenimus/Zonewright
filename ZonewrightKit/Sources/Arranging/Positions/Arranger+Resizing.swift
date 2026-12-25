import DesktopKit
import ZoneModel

extension Arranger {
  /// Larger and smaller, which change a window's size around its middle. An app may keep a size of
  /// its own at the new origin, which would slide the window, so the size it did take then goes back
  /// around the old middle.
  func resizeFocusedWindow(to resized: (ScreenRect, ScreenRect) -> ScreenRect) async -> Outcome {
    await actOnFocusedWindowAndArea { window, area in
      let results = await place([(window, resized(window.frame, area.inner))], for: .resizing) {
        guard case .adjusted(let taken) = $0[0] else { return [] }
        let centered = window.frame.resized(toSizeOf: taken, in: area.inner)
        return centered.matches(taken) ? [] : [Placement(window: window.id, frame: centered)]
      }
      return outcome(of: results[0], for: window.id)
    }
  }
}
