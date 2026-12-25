import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// The Spaces of one display as pictures, in the order of Mission Control. Each is a menu of the
/// layouts it can have.
struct SpacesRow: View {
  private static let largestPicture = CGSize(width: 150, height: 62)

  let arranger: Arranger
  let display: Display
  let choose: (LayoutID?, SpaceID, DisplayID) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      if arranger.displays.count > 1 {
        Text(display.name).font(.callout).foregroundStyle(.secondary).lineLimit(1)
      }
      LazyVGrid(
        columns: [GridItem(.adaptive(minimum: Self.largestPicture.width), spacing: 14)],
        alignment: .leading, spacing: 14
      ) {
        ForEach(Array(arranger.spaces(of: display).enumerated()), id: \.element) { index, space in
          tile(of: space, number: index + 1)
        }
      }
    }
    .padding(.horizontal, PageRowSpace.side)
    .padding(.vertical, 12)
  }

  private func tile(of space: SpaceID, number: Int) -> some View {
    let row = SettingRow.space(space, on: display, in: arranger)
    let own = arranger.library.ownLayout(of: space, on: display.id)
    let layout = own ?? arranger.library.layout(for: display.id)
    let isShowing = arranger.currentSpace(of: display) == space
    let size = Self.largestPicture.fitting(shape: display.usableArea.shape)
    let choice = own?.name ?? "Same as the display"
    let spokenName = "Layout of \(row.title)"
    return Menu {
      Picker(spokenName, selection: selection(for: space, own: own)) {
        Text("Same as the display").tag(LayoutID?.none)
        Divider()
        ForEach(arranger.library.layouts) { Text($0.name).tag(LayoutID?.some($0.id)) }
      }
      .pickerStyle(.inline)
      .labelsHidden()
    } label: {
      VStack(alignment: .leading, spacing: 6) {
        LayoutPicture(zones: layout.zones, lit: isShowing ? .all : .none)
          .frame(width: size.width, height: size.height)
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: 5) {
            Text("Space \(number)").fontWeight(.medium)
            if isShowing { Text("showing now").foregroundStyle(.secondary) }
          }
          HStack(spacing: 4) {
            Text(choice).lineLimit(1)
            Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.bold))
          }
          .foregroundStyle(.secondary)
        }
        .font(.callout)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(.rect)
      // On the label, as else VoiceOver finds a button for each text and picture in it. A stand-in
      // for the whole menu would not open when it is pressed.
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(spokenName)
      .accessibilityValue(isShowing ? "\(choice), showing now" : choice)
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .menuIndicator(.hidden)
    .settingsRow(row)
  }

  private func selection(
    for space: SpaceID, own: ZoneModel.Layout?
  ) -> Binding<LayoutID?> {
    Binding(get: { own?.id }, set: { choose($0, space, display.id) })
  }
}
