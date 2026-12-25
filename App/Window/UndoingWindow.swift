import AppKit

/// Takes the undo and redo keys for the layouts, and leaves them to a text field that is being typed
/// in.
final class UndoingWindow: NSWindow {
  /// Each returns whether it had something to do with the keys.
  var undo: () -> Bool = { false }
  var redo: () -> Bool = { false }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let keys = event.modifierFlags.intersection([.command, .shift, .option, .control])
    if !(firstResponder is NSText), event.charactersIgnoringModifiers?.lowercased() == "z" {
      if keys == .command, undo() { return true }
      if keys == [.command, .shift], redo() { return true }
    }
    return super.performKeyEquivalent(with: event)
  }
}
