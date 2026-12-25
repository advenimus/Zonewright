import Observation
import ServiceManagement

/// Whether macOS opens Zonewright at login. macOS keeps the choice, so it is not saved here.
@MainActor
@Observable
final class LoginItem {
  private(set) var status = SMAppService.mainApp.status
  /// The last change was not made.
  private(set) var failed = false

  var isOn: Bool { status == .enabled || status == .requiresApproval }

  /// The person also turns it on and off in System Settings.
  func refresh() {
    status = SMAppService.mainApp.status
  }

  func set(_ isOn: Bool) {
    do {
      if isOn {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      failed = false
    } catch {
      Log.settings.error(
        "Changing the login item failed: \((error as NSError).code, privacy: .public)")
      failed = true
    }
    refresh()
  }

  func openSystemSettings() {
    SMAppService.openSystemSettingsLoginItems()
  }
}
