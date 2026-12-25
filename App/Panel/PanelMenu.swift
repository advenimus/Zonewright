import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// The "..." menu of the panel.
struct PanelMenu: View {
  let model: PanelModel

  private var arranger: Arranger { model.arranger }
  private var library: Library { model.library }

  var body: some View {
    access
    Group {
      WindowActionButton(action: .snapWindow, perform: run)
      MoveWindowMenu(perform: run)
    }
    .disabled(!model.hasAccess)
    if let next = arranger.nextLayoutInPanel {
      Button("Next layout") { model.run(next) }
        .globalKeyboardShortcut(WindowAction.nextLayout.name)
    }
    if let display = model.display { SpaceLayoutMenu(model: model, display: display) }
    profiles
    Divider()
    Button("Save windows as a scene…") { model.saveScene() }
      .disabled(library.isReadOnly)
    if !library.scenes.isEmpty {
      Menu("Update scene") {
        ForEach(library.scenes) { scene in
          Button(scene.name) { model.run(.updateScene(scene.id)) }
        }
      }
      .disabled(library.isReadOnly)
    }
    Button("Edit scenes…") { model.leave { $0.showSettings(.automation) } }
    Divider()
    if let updates = model.updates {
      Button(updates.waitingVersion.map { "Update to \($0)…" } ?? "Check for updates…") {
        model.leave { _ in updates.check() }
      }
    }
    Button("Help and tour…") { model.leave { $0.showSettings(.about, at: .tour) } }
    Button("About Zonewright") { model.leave { $0.showSettings(.about) } }
    Divider()
    Button("Quit Zonewright") { model.press(.quit) }
      .keyboardShortcut("q")
  }

  /// The notice about a missing access never takes the keyboard, so what it offers is here too.
  @ViewBuilder private var access: some View {
    if arranger.access == .chosenApps {
      Button("Change which apps it can move…") { model.leave { $0.showAccessWindow() } }
    }
    if arranger.accessRequest != nil {
      Button("Dismiss access notice") { arranger.dismissAccessRequest() }
    }
    if arranger.access == .chosenApps || arranger.accessRequest != nil { Divider() }
  }

  /// Left out while there is only one.
  @ViewBuilder private var profiles: some View {
    if library.profiles.count > 1 {
      Menu("Display profile") {
        ForEach(library.profiles) { profile in
          MenuChoice(profile.name, isChosen: library.activeProfile == profile.id) {
            model.run(.activateProfile(profile.id))
          }
        }
      }
    }
  }

  private func run(_ action: WindowAction) {
    model.run(action.command)
  }
}

/// The layout of the Space a display shows. Left out in full screen, when macOS does not let Spaces be
/// read, and when Spaces have no layouts of their own.
private struct SpaceLayoutMenu: View {
  let model: PanelModel
  let display: Display

  var body: some View {
    if let space = model.arranger.currentSpace(of: display) {
      let own = model.library.ownLayout(of: space, on: display.id)
      Menu("Layout of this Space") {
        MenuChoice("Same as the display", isChosen: own == nil) { choose(nil, for: space) }
        Divider()
        ForEach(model.library.layouts) { layout in
          MenuChoice(layout.name, isChosen: own?.id == layout.id) { choose(layout.id, for: space) }
        }
      }
    }
  }

  private func choose(_ layout: LayoutID?, for space: SpaceID) {
    model.run(.switchSpaceLayout(layout, space, display.id))
  }
}

/// An item with a check mark when it is the one in use.
private struct MenuChoice: View {
  let name: String
  let isChosen: Bool
  let choose: () -> Void

  init(_ name: String, isChosen: Bool, choose: @escaping () -> Void) {
    self.name = name
    self.isChosen = isChosen
    self.choose = choose
  }

  var body: some View {
    Toggle(name, isOn: Binding(get: { isChosen }, set: { _ in choose() }))
  }
}
