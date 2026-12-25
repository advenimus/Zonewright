import AppKit

extension NSSavePanel {
  /// Shows the panel over the window in front, and tells whether the person confirmed it.
  @MainActor
  func isConfirmed() async -> Bool {
    guard let window = NSApp.keyWindow else { return await begin() == .OK }
    return await beginSheetModal(for: window) == .OK
  }
}
