import Arranging
import Library
import SwiftUI

/// What few people change about the app, and what to sync.
struct GeneralMoreOptions: View {
  let sync: CloudSync?

  @Bindable private var look = AppLook.shared

  var body: some View {
    MoreOptions(on: .general) {
      VStack(alignment: .leading, spacing: 16) {
        PageGroup { SwitchRow(row: .dockIcon, isOn: $look.settings.showsDockIcon) }
        if let sync, sync.settings.isOn { SyncedKindRows(sync: sync) }
      }
    }
  }
}

private struct SyncedKindRows: View {
  @Bindable var sync: CloudSync

  var body: some View {
    PageGroup {
      ForEach(SyncedKind.allCases, id: \.self) { kind in
        SwitchRow(row: .synced(kind), isOn: isSynced(kind))
      }
    }
  }

  private func isSynced(_ kind: SyncedKind) -> Binding<Bool> {
    Binding {
      sync.settings.kinds.contains(kind)
    } set: { isOn in
      if isOn { sync.settings.kinds.insert(kind) } else { sync.settings.kinds.remove(kind) }
    }
  }
}
