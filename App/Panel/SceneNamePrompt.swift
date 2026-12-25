import AppKit

/// Asks for the name of a new scene, as the panel has closed by then.
@MainActor
enum SceneNamePrompt {
  private static let fieldSize = NSSize(width: 260, height: 24)

  /// Nil when the person cancels.
  static func ask(suggesting suggestion: String) -> String? {
    let alert = NSAlert()
    alert.messageText = "Save Scene"
    alert.informativeText = "Saves where your open windows are now."
    let field = NSTextField(string: suggestion)
    field.frame.size = fieldSize
    field.setAccessibilityLabel("Name")
    alert.accessoryView = field
    alert.addButton(withTitle: "Save")
    alert.addButton(withTitle: "Cancel")
    alert.window.initialFirstResponder = field
    NSApplication.shared.activate()
    let response = alert.runModal()
    FocusReturn.leaveIfNoWindow(but: alert.window)
    return response == .alertFirstButtonReturn ? field.stringValue : nil
  }
}
