import Arranging
import DesktopKit
import Observation

/// Tells the person about access: a window when Zonewright has none, and a notice when a command needs
/// one more app.
@MainActor
final class AccessGuide: AppPart {
  private let arranger: Arranger
  private let window = AccessWindow()
  private let notice = NoticePanel()

  init(arranger: Arranger) {
    self.arranger = arranger
  }

  func start() {
    Task { await respondToAccess() }
    Task { await showRequests() }
  }

  func showWindow() {
    window.show(arranger.access == .chosenApps ? .changeChosenApps : .accessNeeded)
  }

  private func respondToAccess() async {
    var previous: Access?
    for await access in Observations({ [arranger] in arranger.access }) {
      guard let access, access != previous else { continue }
      Log.access.notice("Access is now: \(String(describing: access), privacy: .public)")
      if access == .none {
        window.show(previous == nil ? .accessNeeded : .accessRemoved)
      } else {
        window.close()
      }
      previous = access
    }
  }

  private func showRequests() async {
    for await request in Observations({ [arranger] in arranger.accessRequest }) {
      if let request {
        let text = AccessNoticeText(request)
        notice.show(
          AccessNoticeView(text: text) { [arranger] in arranger.dismissAccessRequest() },
          announcing: "\(text.title). \(text.explanation)")
      } else {
        notice.close()
      }
    }
  }
}
