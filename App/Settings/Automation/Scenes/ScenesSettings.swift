import Arranging
import Library
import SwiftUI

/// The scenes as cards, and the way to save one.
struct ScenesSettings: View {
  /// What the name asked for is for.
  private enum Naming {
    case new
    case rename(SceneID)
  }

  private static let narrowestCard = 200.0

  let arranger: Arranger

  @State private var naming: Naming?
  @State private var name = ""
  @State private var deleting: SavedScene?
  @State private var failure: String?

  private var library: Library { arranger.library }

  var body: some View {
    PagePart("Scenes", note: "Bring a set of windows back to where they were.") {
      Group {
        if library.scenes.isEmpty {
          EmptyPart(text: ScenesText.empty) {
            EmptyScenePicture()
          } action: {
            saveButton
          }
        } else {
          SceneCardRows(items: library.scenes, narrowest: Self.narrowestCard) { scene in
            SceneCard(scene: scene, arranger: arranger, actions: actions(on: scene))
          }
        }
      }
      .disabled(library.isReadOnly)
    } trailing: {
      HStack(spacing: 8) {
        HelpButton(subject: "scenes", text: ScenesText.explanation)
        if !library.scenes.isEmpty {
          saveButton.disabled(library.isReadOnly)
        }
      }
    }
    .alert(namingTitle, isPresented: $naming.isPresent(), presenting: naming) { naming in
      TextField("Name", text: $name)
      Button("Save") { save(naming) }
      Button("Cancel", role: .cancel) {}
    }
    .confirmationDialog(
      "Delete \(deleting?.name ?? "scene")?", isPresented: $deleting.isPresent(),
      presenting: deleting
    ) { scene in
      Button("Delete", role: .destructive) { delete(scene.id) }
    } message: { _ in
      Text("You cannot undo this.")
    }
    .alert("Scenes", isPresented: $failure.isPresent(), presenting: failure) { _ in
    } message: {
      Text($0)
    }
  }

  private var saveButton: some View {
    Button(SettingRow.saveScene.title) {
      ask(for: .new, suggesting: ScenesText.suggestedName(besides: library.scenes))
    }
    .settingsRow(.saveScene)
  }

  private func actions(on scene: SavedScene) -> SceneCard.Actions {
    SceneCard.Actions(
      restore: { perform(.restoreScene(scene.id)) },
      update: { perform(.updateScene(scene.id)) },
      rename: { ask(for: .rename(scene.id), suggesting: scene.name) },
      delete: { deleting = scene },
      setOpensMissingApps: { opens in
        change { () throws(LibraryError) in
          try library.setOpensMissingApps(opens, for: scene.id)
        }
      })
  }

  private var namingTitle: String {
    switch naming {
    case .rename: "Rename Scene"
    case .new, nil: "Save Scene"
    }
  }

  private func ask(for naming: Naming, suggesting suggestion: String) {
    name = suggestion
    self.naming = naming
  }

  private func save(_ naming: Naming) {
    switch naming {
    case .new: perform(.saveScene(name))
    case .rename(let scene):
      change { () throws(LibraryError) in try library.renameScene(scene, to: name) }
    }
  }

  private func delete(_ scene: SceneID) {
    change { () throws(LibraryError) in try library.deleteScene(scene) }
  }

  private func perform(_ command: Command) {
    Task { failure = ScenesText.failure(of: await arranger.perform(command)) }
  }

  private func change(_ edit: () throws(LibraryError) -> Void) {
    do {
      try edit()
    } catch {
      failure = ScenesText.message(for: error)
    }
  }
}
