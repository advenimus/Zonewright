import KeyboardShortcuts
import SwiftUI

/// A menu item for a window action, with its shortcut beside it.
struct WindowActionButton: View {
  let action: WindowAction
  let perform: (WindowAction) -> Void

  var body: some View {
    Button(action.title) { perform(action) }
      .globalKeyboardShortcut(action.name)
  }
}
