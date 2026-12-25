import DesktopKit
import SwiftUI

struct AccessNoticeView: View {
  let text: AccessNoticeText
  let onDismiss: () -> Void

  var body: some View {
    NoticeView(
      title: text.title, explanation: text.explanation, actionTitle: "Open System Settings",
      action: { SystemSettingsPage.accessibility.open() }, onDismiss: onDismiss)
  }
}

#Preview("One app") {
  AccessNoticeView(text: AccessNoticeText(.app(.init(rawValue: "com.apple.finder")))) {}
}
#Preview("All apps") { AccessNoticeView(text: AccessNoticeText(.allApps)) {} }
