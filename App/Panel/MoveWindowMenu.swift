import SwiftUI

/// Everything that moves the window in front from where it is.
struct MoveWindowMenu: View {
  let perform: (WindowAction) -> Void

  var body: some View {
    Menu("Move window") {
      ForEach(WindowAction.zoneMenus) { menu in
        Menu(menu.title) { buttons(for: menu.actions) }
      }
      ForEach(WindowAction.menuGroups) { group in
        Section { buttons(for: group.actions) }
      }
    }
  }

  private func buttons(for actions: [WindowAction]) -> some View {
    ForEach(actions) { WindowActionButton(action: $0, perform: perform) }
  }
}
