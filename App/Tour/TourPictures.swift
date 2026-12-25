import Arranging
import SwiftUI
import ZoneModel

/// The picture of each step, drawn with the views that draw zones elsewhere.
struct TourPicture: View {
  static let size = CGSize(width: 410, height: 190)

  let step: TourStep
  let arranger: Arranger
  let facts: TourFacts

  var body: some View {
    VStack(spacing: 14) {
      switch step {
      case .drag:
        SnappingPreview(arranger: arranger)
        Keycap(facts.snapKey)
      case .keyboard:
        SnappingPreview(
          arranger: arranger, layout: .mainAndSidebar, target: 0, alwaysShowsNumbers: true)
        if let keys = facts.zoneOneKeys { Keycap(keys) }
      case .editor:
        EditorPicture()
      case .greenButton:
        GreenButtonPicture()
      }
    }
    .frame(width: Self.size.width, height: Self.size.height)
    .accessibilityHidden(true)
  }
}

private struct Keycap: View {
  let keys: String

  init(_ keys: String) {
    self.keys = keys
  }

  var body: some View {
    Text(keys)
      .font(.system(.body, design: .rounded).weight(.medium))
      .padding(.horizontal, 12)
      .padding(.vertical, 5)
      .background(.quaternary, in: .rect(cornerRadius: 6))
      .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.tertiary, lineWidth: 1) }
  }
}

/// A layout as the editor shows it, with one zone selected.
private struct EditorPicture: View {
  private static let size = CGSize(width: 300, height: 164)

  private let zones = Layout.mainAndSidebar.zones

  var body: some View {
    DesktopPicture(zones: zones, display: nil, lit: [zones[0].id])
      .overlay(alignment: .topLeading) {
        SelectionFrame(frame: zones[0].frame(in: Self.size))
      }
      .frame(width: Self.size.width, height: Self.size.height)
  }
}

/// A window's buttons, with the picker under the green one.
private struct GreenButtonPicture: View {
  private static let mapSize = CGSize(width: 212, height: 84)

  var body: some View {
    PreviewDesktop(size: TourPicture.size) {
      VStack(alignment: .leading, spacing: 4) {
        HStack(spacing: 8) {
          ForEach([Color.red, .yellow, .green], id: \.self) {
            Circle().fill($0).frame(width: 12, height: 12)
          }
        }
        .padding(.leading, 12)
        .padding(.top, 10)
        PickerView(zones: Layout.mainAndSidebar.zones, mapSize: Self.mapSize) { _ in }
          .frame(
            width: GreenPicker.width,
            height: Self.mapSize.height + GreenPicker.rowHeight + GreenPicker.spacing
              + 2 * GreenPicker.padding
          )
          .padding(.leading, 36)
          .allowsHitTesting(false)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(.background.opacity(0.85), in: .rect(cornerRadius: 10))
      .padding([.leading, .top], 18)
    }
  }
}
