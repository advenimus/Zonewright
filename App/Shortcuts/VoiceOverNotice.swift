import AppKit
import Observation

/// Says so each time VoiceOver pauses the Control Option shortcuts, and offers the other set.
@MainActor
final class VoiceOverNotice: AppPart {
  private let keys: ShortcutKeys
  private let notice = NoticePanel()

  init(keys: ShortcutKeys) {
    self.keys = keys
  }

  func start() {
    Task {
      var wasPaused = false
      for await isPaused in Observations({ [keys] in keys.board.hasPausedShortcuts })
      where isPaused != wasPaused {
        if isPaused { show() } else { notice.close() }
        wasPaused = isPaused
      }
    }
  }

  private func show() {
    notice.show(
      NoticeView(
        title: ShortcutsText.pausedTitle, explanation: ShortcutsText.pausedExplanation,
        actionTitle: ShortcutsText.useControlCommand,
        action: { [keys] in keys.use(.controlCommand) },
        onDismiss: { [notice] in notice.close() }),
      announcing: "\(ShortcutsText.pausedTitle). \(ShortcutsText.pausedExplanation)")
  }
}
