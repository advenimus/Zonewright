import DesktopKit

/// What the Arranger keeps to show the zones while the snap key is held on its own.
struct HoldWatch {
  /// Reads the held modifier keys while hold to preview is on.
  var keyChanges: Task<Void, Never>?
  var keys: ModifierKeys = []
  /// Waits out the delay, shows the zones, and then looks for what ends them.
  var preview: Task<Void, Never>?
}
