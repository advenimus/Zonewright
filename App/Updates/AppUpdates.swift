import AppKit
import Observation
import Sparkle

/// Looks for a newer release once a day and when asked, and lets Sparkle offer and install it.
@MainActor
@Observable
final class AppUpdates: AppPart {
  /// A release found while the person was working elsewhere, until they look at it.
  private(set) var waitingVersion: String?

  /// Sparkle keeps the choice, so it is not in `Preferences`.
  var checksByItself: Bool {
    didSet { sparkle.updater.automaticallyChecksForUpdates = checksByItself }
  }

  @ObservationIgnored private let sparkle: SPUStandardUpdaterController
  @ObservationIgnored private let reminder: UpdateReminder

  /// Nil in a build without the key that updates are checked with, as every build from a fresh clone
  /// is.
  init?() {
    let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
    guard let key, !key.isEmpty else { return nil }
    let reminder = UpdateReminder()
    self.reminder = reminder
    sparkle = SPUStandardUpdaterController(
      startingUpdater: false, updaterDelegate: nil, userDriverDelegate: reminder)
    checksByItself = sparkle.updater.automaticallyChecksForUpdates
    reminder.updates = self
  }

  func start() {
    do {
      try sparkle.updater.start()
    } catch {
      Log.updates.error(
        "Updates did not start: \((error as NSError).code, privacy: .public)")
    }
  }

  /// Also brings forward an update that is waiting or under way.
  func check() {
    reminder.stop()
    sparkle.updater.checkForUpdates()
  }

  /// Whether Sparkle has a window up, or is between one and the next.
  var isShowing: Bool {
    sparkle.updater.sessionInProgress && waitingVersion == nil
  }

  fileprivate func wait(with version: String) {
    waitingVersion = version
  }

  fileprivate func stopWaiting() {
    waitingVersion = nil
  }
}

/// Tells of an update without taking the keyboard from the app in front. Sparkle would show its window
/// behind that app's, where it goes unseen.
@MainActor
private final class UpdateReminder: NSObject {
  weak var updates: AppUpdates?
  private let notice = NoticePanel()

  private func remind(of version: String) {
    updates?.wait(with: version)
    let title = UpdatesText.available(version)
    notice.show(
      NoticeView(
        title: title, explanation: UpdatesText.reminder, actionTitle: UpdatesText.show,
        action: { [weak self] in self?.updates?.check() },
        onDismiss: { [notice] in notice.close() }),
      announcing: "\(title). \(UpdatesText.reminder)")
  }

  func stop() {
    notice.close()
    updates?.stopWaiting()
  }
}

extension UpdateReminder: @MainActor SPUStandardUserDriverDelegate {
  var supportsGentleScheduledUpdateReminders: Bool { true }

  /// Right after launch Sparkle brings its window to the front itself.
  func standardUserDriverShouldHandleShowingScheduledUpdate(
    _ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool
  ) -> Bool {
    immediateFocus
  }

  func standardUserDriverWillHandleShowingUpdate(
    _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
  ) {
    if !handleShowingUpdate { remind(of: update.displayVersionString) }
  }

  func standardUserDriverWillFinishUpdateSession() {
    stop()
    // Sparkle closes its last window after this.
    Task { FocusReturn.leaveIfNoWindow() }
  }
}
