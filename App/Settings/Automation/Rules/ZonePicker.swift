import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// Display, layout, zone: the zone is clicked on the picture.
struct ZonePicker: View {
  private static let width = 332.0
  private static let map = CGSize(width: 300, height: 160)

  let zone: ZoneID
  let display: DisplayID
  let arranger: Arranger
  let place: (ZoneID?, DisplayID) -> Void

  private var library: Library { arranger.library }

  var body: some View {
    let connected = arranger.displays.first { $0.id == display }
    let layout = library.layout(with: zone)
    let size = Self.map.fitting(
      shape: (connected ?? arranger.displays.first)?.usableArea.shape ?? 1.6)
    VStack(alignment: .leading, spacing: 12) {
      if arranger.displays.count > 1 || connected == nil {
        Picker("Display", selection: Binding(get: { display }, set: { place(zone, $0) })) {
          ForEach(arranger.displays) { Text($0.name).tag($0.id) }
          if connected == nil { Text("Not connected").tag(display) }
        }
      }
      Picker("Layout", selection: layoutChoice(from: layout)) {
        if layout == nil { Text("Choose a layout").tag(LayoutID?.none) }
        ForEach(library.layouts.filter { !$0.zones.isEmpty }) {
          Text($0.name).tag(LayoutID?.some($0.id))
        }
      }
      if let layout {
        DesktopPicture(
          zones: layout.zones, display: connected?.id, lit: [zone], largestNumber: 18
        ) { place($0, display) }
        .frame(width: size.width, height: size.height)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Zones of \(layout.name)")
      }
    }
    .padding(16)
    .frame(width: Self.width)
  }

  /// Another layout starts at the zone with the same number, where it has that many.
  private func layoutChoice(from current: ZoneModel.Layout?) -> Binding<LayoutID?> {
    Binding(
      get: { current?.id },
      set: { chosen in
        guard let layout = library.layouts.first(where: { $0.id == chosen }) else { return }
        let number = current?.zones.firstIndex { $0.id == zone } ?? 0
        let zones = layout.zones
        place((zones.indices.contains(number) ? zones[number] : zones.first)?.id, display)
      })
  }
}
