import Arranging
import SwiftUI

/// Says what keeps an action link from doing what it asks.
@MainActor
final class LinkNotices {
  private let panel = NoticePanel()

  func tell(of result: LinkResult, openSettings: @escaping () -> Void) {
    switch result {
    case .actionsOff:
      show(
        title: LinkText.offTitle, explanation: LinkText.offExplanation,
        action: (
          "Open Settings",
          { [panel] in
            panel.close()
            openSettings()
          }
        ))
    case .unusable:
      show(title: LinkText.failureTitle, explanation: LinkText.unusable)
    case .ran(let outcome):
      Log.commands.notice("Link: \(outcome.summary, privacy: .public)")
      // A missing app has a notice of its own.
      if case .needsAccess(let apps) = outcome, !apps.isEmpty { return }
      if let failure = AutomationText.failure(of: outcome) {
        show(title: LinkText.failureTitle, explanation: failure)
      }
    case .layout, .ignored:
      break
    }
  }

  private func show(
    title: String, explanation: String, action: (title: String, run: () -> Void)? = nil
  ) {
    panel.show(
      NoticeView(
        title: title, explanation: explanation, actionTitle: action?.title,
        action: action?.run ?? {}, dismissTitle: action == nil ? "OK" : "Not Now",
        onDismiss: { [panel] in panel.close() }),
      announcing: "\(title). \(explanation)")
  }
}
