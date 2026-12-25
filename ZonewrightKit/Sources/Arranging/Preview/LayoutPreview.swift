import DesktopKit
import ZoneModel

/// The zones of one layout, on show on one display for a moment.
struct LayoutPreview {
  let layout: LayoutID
  let display: DisplayID
  /// The displays as they were when it began.
  let displays: [Display]
  /// Ends it when the moment is over.
  var end: Task<Void, Never>
}
