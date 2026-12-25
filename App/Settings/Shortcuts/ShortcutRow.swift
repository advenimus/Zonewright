import Arranging
import Library
import SwiftUI
import ZoneModel

/// One action with its picture and recorder, and what is wrong with its shortcut, if anything.
struct ShortcutRow: View {
  let action: WindowAction
  let state: ShortcutState
  let group: String

  @Environment(ShortcutKeys.self) private var keys

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      ShortcutRecorder(action: action, state: state) {
        ActionPictureView(picture: ActionPicture(action.command), arranger: keys.arranger)
        Text(action.title)
          .lineLimit(2)
          .help(action.title)
          .accessibilityHidden(true)
      }
      if let note {
        Label(note, systemImage: "exclamationmark.triangle.fill")
          .font(.callout)
          .foregroundStyle(Color.trouble)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .padding(.vertical, 5)
    .settingsRow(.shortcut(action.id, action.title, in: group))
  }

  private var note: String? {
    if case .paused = state { return ShortcutsText.paused }
    return keys.warning(for: action, on: keys.board)
  }
}

extension ShortcutKeys {
  /// What keeps the shortcut of an action from working, or may do so. A pause for VoiceOver is not
  /// counted, as the page says that once for all.
  func warning(for action: WindowAction, on board: ShortcutBoard) -> String? {
    if refused.contains(action.id) { return ShortcutsText.notRegistered }
    return switch board.state(of: action.id) {
    case .unset, .paused: nil
    case .taken(let taken, let owner):
      ShortcutsText.used(taken.shortcut.description, by: title(of: owner)) + "."
    case .on(let on): on.shortcut.isTakenBySystem ? ShortcutsText.usedByMacOS : nil
    }
  }
}
