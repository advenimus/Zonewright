import DesktopKit

/// What the Arranger keeps to dim everything but the window in use.
struct FocusWatch {
  var looks: Task<Void, Never>?
  /// The window that is left bright.
  var window: WindowID?
}
