import SwiftUI

/// A text field whose text takes effect on Return, or when the person goes elsewhere. Escape takes
/// back what was typed.
struct CommittedTextField: View {
  let title: String
  let value: String
  /// What it shows while it is empty.
  var prompt = ""
  /// It must name what it changes, as it can run after something else has been chosen.
  let commit: (String) -> Void

  @State private var text = ""
  /// What the field was last given. Only a text that differs from it was typed.
  @State private var given = ""
  @State private var commits = 0
  @FocusState private var isFocused: Bool

  var body: some View {
    TextField(title, text: $text, prompt: Text(prompt))
      .accessibilityLabel(title)
      .focused($isFocused)
      .onSubmit(commitChange)
      .onExitCommand {
        showValue()
        isFocused = false
      }
      .onChange(of: isFocused) { if !isFocused { commitChange() } }
      .onChange(of: value, initial: true) { showValue() }
      // What was not taken, such as a blank name, gives way to what is there.
      .onChange(of: commits) { showValue() }
      .onDisappear(perform: commitChange)
  }

  private func showValue() {
    text = value
    given = value
  }

  private func commitChange() {
    guard text != given else { return }
    commit(text)
    commits += 1
  }
}
