import DesktopKit
import SwiftUI
import ZoneModel

/// The ways to begin a layout.
struct NewLayoutMenu: View {
  let model: EditorModel
  /// The one whose windows can become zones.
  let display: Display?
  /// Runs once there is a new layout, which is then the one of the model.
  let onAdd: () -> Void

  var body: some View {
    Menu("New layout") {
      blank
      Button("From a template…") { model.sheet = .newLayout }
      Button("From the windows on screen", action: capture)
        .disabled(display == nil)
      Divider()
      Button("Import…") { Task { await model.chooseFilesToImport() } }
    }
    .fixedSize()
    .background {
      // A menu shows its keys and hears them only while it is open.
      blank.opacity(0).accessibilityHidden(true)
    }
    .disabled(!model.canEdit)
  }

  private var blank: some View {
    Button("Blank") {
      if model.addLayout(named: "New layout", zones: Zone.blank()) { onAdd() }
    }
    .keyboardShortcut("n")
  }

  private func capture() {
    guard let display else { return }
    Task {
      if let problem = await model.addLayoutFromWindows(on: display.id) {
        model.failure = problem
      } else {
        onAdd()
      }
    }
  }
}
