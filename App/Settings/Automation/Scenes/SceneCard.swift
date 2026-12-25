import Arranging
import Library
import SwiftUI

/// A scene as a picture with its name. A click restores it, and the rest is in its menu.
struct SceneCard: View {
  struct Actions {
    let restore: () -> Void
    let update: () -> Void
    let rename: () -> Void
    let delete: () -> Void
    let setOpensMissingApps: (Bool) -> Void
  }

  let scene: SavedScene
  let arranger: Arranger
  let actions: Actions

  @Environment(ShortcutKeys.self) private var keys
  @Environment(WindowNavigation.self) private var navigation
  @State private var isHovered = false

  var body: some View {
    let shortcut = WindowAction.restoring(scene)
    let combo = keys.board.state(of: shortcut.id).keys
    let summary = ScenesText.summary(of: scene)
    VStack(alignment: .leading, spacing: 0) {
      Button(action: actions.restore) {
        SceneScreens(maps: SceneMap.maps(of: scene, on: arranger.displays))
          .padding(12)
          .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .help("Restore \(scene.name): \(summary)")
      .accessibilityLabel("Restore \(scene.name)")
      .accessibilityValue(summary)
      .accessibilityActions { menu(shortcut, hasKeys: combo != nil) }
      HStack(spacing: 6) {
        Text(scene.name)
          .fontWeight(.medium)
          .lineLimit(1)
          .help(scene.name)
        Spacer(minLength: 2)
        if let combo { KeysText(combo.shortcut.description) }
        DotsMenu("More for \(scene.name)") { menu(shortcut, hasKeys: combo != nil) }
      }
      .padding(.leading, 12)
      .padding(.trailing, 6)
      .padding(.bottom, 7)
    }
    .background(isHovered ? PageGrey.raisedCard : .card, in: PageShape.card)
    .onHover { isHovered = $0 }
    .contextMenu { menu(shortcut, hasKeys: combo != nil) }
    .settingsRow(.scene(scene), on: PageShape.card)
  }

  @ViewBuilder private func menu(_ shortcut: WindowAction, hasKeys: Bool) -> some View {
    Button("Restore", action: actions.restore)
    Button("Update to the current windows", action: actions.update)
    Toggle(
      "Open missing apps",
      isOn: Binding(get: { scene.opensMissingApps }, set: { actions.setOpensMissingApps($0) }))
    Button(hasKeys ? "Change shortcut…" : "Set a shortcut…") {
      navigation.place.show(
        .shortcut(shortcut.id, shortcut.title, in: ""), on: .shortcuts)
    }
    Divider()
    Button("Rename…", action: actions.rename)
    Button("Delete…", role: .destructive, action: actions.delete)
  }
}
