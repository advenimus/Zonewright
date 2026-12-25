import AppKit
import Arranging
import SwiftUI

/// The icon, the version in use, and a newer one that is waiting.
struct VersionRow: View {
  /// Nil in a build that cannot check updates.
  let updates: AppUpdates?

  var body: some View {
    HStack(spacing: 14) {
      Image(nsImage: NSApp.applicationIconImage)
        .resizable()
        .frame(width: 64, height: 64)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text("Zonewright").font(.title2.weight(.semibold))
        Text("Version \(Bundle.main.version)")
          .foregroundStyle(.secondary)
          .textSelection(.enabled)
        if let waiting = updates?.waitingVersion {
          Text("\(UpdatesText.available(waiting)).").foregroundStyle(.secondary)
        }
      }
      .accessibilityElement(children: .combine)
      Spacer(minLength: 8)
      if let updates { button(updates) }
    }
    .padding(PageRowSpace.side)
    .settingsRow(.version, on: PageShape.card)
  }

  @ViewBuilder private func button(_ updates: AppUpdates) -> some View {
    if updates.waitingVersion == nil {
      Button("Check for updates") { updates.check() }
    } else {
      Button(UpdatesText.show) { updates.check() }
        .buttonStyle(.borderedProminent)
        .tint(.zoneAccent)
    }
  }
}
