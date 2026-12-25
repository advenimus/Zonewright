import Arranging
import Library
import SwiftUI

/// The keys held during a drag.
struct SnapKeysPart: View {
  @Bindable var arranger: Arranger

  private static let swapNote =
    "The two keys are never the same. Choosing the other one's key swaps them."
  private static let controlNote = """
    With Control, begin the drag first, then hold the key. Held from the start, it keeps the window \
    in place until you let go.
    """

  var body: some View {
    PagePart("Keys") {
      VStack(alignment: .leading, spacing: 8) {
        PageGroup {
          KeyRow(row: .snapKey, key: $arranger.snapSettings.snapKey)
          KeyRow(row: .spanKey, key: $arranger.snapSettings.spanKey)
        }
        .help(Self.swapNote)
        if arranger.snapSettings.snapKey == .control {
          PageNote(Self.controlNote)
            .padding(.horizontal, PageRowSpace.side)
        }
      }
    }
  }
}

private struct KeyRow: View {
  let row: SettingRow
  @Binding var key: DragKey

  var body: some View {
    PageRow(row: row) {
      Picker(row.title, selection: $key) {
        ForEach(DragKey.allCases, id: \.self) { Text($0.title) }
      }
      .labelsHidden()
      .frame(width: 110)
    }
  }
}
