import DesktopKit
import Library
import ZoneModel

/// Where the arrow keys go in the panel.
extension Arranger {
  /// From top to bottom, as the panel shows them.
  func panelRows(under banner: PanelBanner?) -> [PanelRow] {
    var rows: [PanelRow] = []
    if banner != nil { rows.append(PanelRow([.banner], columns: 1)) }
    if displays.count > 1 {
      rows.append(
        PanelRow(displays.leftToRight.map { .display($0.id) }, columns: displays.count))
    }
    let zones = zonesInPanel
    if !zones.isEmpty {
      rows.append(
        PanelRow(
          zones.map { .init(spot: .zone($0.id), middle: $0.bounds.x + $0.bounds.width / 2) }))
    }
    rows += PanelRow.grid(
      library.layouts.map { .layout($0.id) } + [.newLayout], columns: MenuPanel.columns)
    rows.append(
      PanelRow(PanelAction.allCases.map(PanelSpot.action), columns: PanelAction.allCases.count))
    rows += PanelRow.grid(library.scenes.map { .scene($0.id) }, columns: MenuPanel.columns)
    rows.append(
      PanelRow([
        .init(spot: .editLayouts, middle: 0.15), .init(spot: .settings, middle: 0.45),
        .init(spot: .more, middle: 1),
      ]))
    return rows
  }

  /// Zones lie as on the display. Everything else is in rows above and below them.
  func moveInPanel(_ direction: Direction, rows: [PanelRow]) {
    guard let spot = panel?.spot, let row = rows.firstIndex(where: { $0.index(of: spot) != nil }),
      let index = rows[row].index(of: spot)
    else { return setPanelSpot(zoneToEnter ?? rows.first?.places.first?.spot, fromKeys: true) }
    if case .zone(let zone) = spot {
      panel?.lastZone = zone
      let next = zoneInPanel(nextTo: index, direction)
      if next != nil || direction == .left || direction == .right {
        return setPanelSpot(.zone(next ?? zone), fromKeys: true)
      }
    }
    let next: PanelSpot? =
      switch direction {
      case .left, .right: rows[row].spot(beside: index, direction)
      case .up: enter(row - 1, of: rows, from: rows[row].places[index].middle)
      case .down: enter(row + 1, of: rows, from: rows[row].places[index].middle)
      }
    setPanelSpot(next ?? spot, fromKeys: true)
  }

  private func enter(_ row: Int, of rows: [PanelRow], from middle: Double) -> PanelSpot? {
    guard rows.indices.contains(row) else { return nil }
    return switch rows[row].places.first?.spot {
    case .zone: zoneToEnter
    case .display: panelDisplay.map { .display($0.id) }
    default: rows[row].nearest(to: middle)
    }
  }

  /// The one the arrows left, or else the one the window in front is in, or else the first.
  private var zoneToEnter: PanelSpot? {
    let zones = zonesInPanel.map(\.id)
    let wanted = [panel?.lastZone, zonesOfPanelWindow.first].compactMap { $0 }
    return (wanted.first(where: zones.contains) ?? zones.first).map(PanelSpot.zone)
  }

  private func zoneInPanel(nextTo index: Int, _ direction: Direction) -> ZoneID? {
    let zones = zonesInPanel
    let area = panelDisplay.map { ZonedArea(zones: zones, usableArea: $0.usableArea) }
    return area?.index(nextTo: index, direction).map { zones[$0].id }
  }
}
