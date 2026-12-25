import Library
import SwiftUI

/// Whether macOS opens Zonewright at login, and the way to allow it when macOS wants that.
struct LoginRows: View {
  @State private var loginItem = LoginItem()
  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    PageRow(row: .launchAtLogin, note: note) {
      if loginItem.status == .requiresApproval {
        Button("Open Login Items") { loginItem.openSystemSettings() }
      }
      PageSwitch(
        SettingRow.launchAtLogin.title,
        isOn: Binding(get: { loginItem.isOn }, set: { loginItem.set($0) }))
    }
    // On appearing, and on each return to the window, as from System Settings.
    .task(id: appearsActive) { loginItem.refresh() }
  }

  private var note: String? {
    if loginItem.failed {
      "macOS did not make that change."
    } else if loginItem.status == .requiresApproval {
      "Allow Zonewright under Login Items in System Settings."
    } else {
      nil
    }
  }
}
