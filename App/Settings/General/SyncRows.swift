import Library
import SwiftUI

/// Turns iCloud sync on and off, and says how it goes. What syncs is under "More options".
struct SyncRows: View {
  @Bindable var sync: CloudSync

  var body: some View {
    SwitchRow(row: .sync, note: SyncText.explanation, isOn: $sync.settings.isOn)
    if sync.settings.isOn { status }
  }

  private var status: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 10) {
        Label(SyncText.title(of: sync.state), systemImage: symbol)
          .foregroundStyle(isTroubled ? AnyShapeStyle(Color.trouble) : AnyShapeStyle(.secondary))
          .accessibilityElement(children: .combine)
          .accessibilityLabel("Status: \(SyncText.title(of: sync.state))")
        Spacer(minLength: 8)
        Button("Sync now") { sync.syncNow() }
      }
      if let advice = SyncText.advice(on: sync.state) { PageNote(advice) }
      if sync.hasNewerItems { PageNote(SyncText.newerItems) }
    }
    .padding(.horizontal, PageRowSpace.side)
    .padding(.vertical, PageRowSpace.above)
    .frame(minHeight: PageRowSpace.lowest)
  }

  private var isTroubled: Bool {
    switch sync.state {
    case .off, .waiting, .upToDate: false
    case .notSignedIn, .storageFull, .notSaved: true
    }
  }

  private var symbol: String {
    switch sync.state {
    case .off: "icloud.slash"
    case .waiting: "icloud"
    case .upToDate: "checkmark.icloud"
    case .notSignedIn, .storageFull, .notSaved: "exclamationmark.icloud"
    }
  }
}
