import Arranging
import DesktopKit
import SwiftUI
import ZoneModel

/// The display with the zones of its layout. A click on one moves the window in front there. While a
/// layout is pointed at, it shows that one.
struct PanelPicture: View {
  private static let largest = CGSize(width: PanelView.width, height: 168)

  let model: PanelModel
  @Namespace private var glide
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    if let display = model.display, let used = model.layoutInUse {
      let tried = model.arranger.layoutTriedInPanel
      let size = Self.largest.fitting(shape: display.usableArea.shape)
      let zones = (tried ?? used).zones
      let home = model.arranger.zonesOfPanelWindow
      let lit = pointedZone.map { [$0] } ?? home
      DesktopPicture(
        zones: zones, display: display.id, lit: tried == nil ? Set(lit) : [],
        softlyLit: tried == nil ? Set(home) : Set(zones.map(\.id)), point: point,
        pick: { if tried == nil { model.press(.zone($0)) } }
      ) { zone in
        if tried == nil { mark(on: zone, isHere: zone.zone.id == lit.first) }
      }
      .frame(width: size.width, height: size.height)
      .opacity(isUsable(used) ? 1 : 0.45)
      .animation(
        reducesMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85), value: lit
      )
      .frame(maxWidth: .infinity)
      .accessibilityElement(children: .contain)
      .accessibilityLabel(
        "Zones of \(used.name). Choose one to move \(PanelText.window(in: model)) there")
    }
  }

  /// Its number, with the icon of the window in front where that is or would go.
  private func mark(on zone: MapZone, isHere: Bool) -> some View {
    HStack(spacing: 7) {
      if isHere, let app = model.panel?.window?.app {
        AppIcon(app: app, size: min(28, zone.room.height * 0.5, zone.room.width * 0.4))
          .matchedGeometryEffect(id: "window", in: glide)
      }
      ZoneMapNumber(zone, largest: 21)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .overlay {
      if model.panel?.spot == .zone(zone.zone.id), model.panel?.isSpotFromKeys == true {
        Rectangle().strokeBorder(Color.onZoneAccent, lineWidth: 2.5)
      }
    }
  }

  private var pointedZone: ZoneID? {
    if case .zone(let zone) = model.panel?.spot { zone } else { nil }
  }

  private func isUsable(_ layout: ZoneModel.Layout) -> Bool {
    layout.zones.first.map { model.arranger.obstacle(to: .zone($0.id)) == nil } ?? true
  }

  private func point(at zone: ZoneID?) {
    if let zone {
      model.point(at: .zone(zone), isInside: true)
    } else if let pointedZone {
      model.point(at: .zone(pointedZone), isInside: false)
    }
  }
}

/// One line that says what a press would do, with the shortcut for it.
struct PanelCaption: View {
  let caption: PanelText.Caption

  var body: some View {
    HStack(spacing: 7) {
      if caption.isTrouble {
        Image(systemName: "exclamationmark.circle.fill").accessibilityHidden(true)
      }
      Text(caption.text)
        .lineLimit(1)
        .truncationMode(.middle)
      Spacer(minLength: 6)
      if let keys = caption.keys { KeysText(keys) }
    }
    .font(.callout)
    .foregroundStyle(caption.isTrouble ? AnyShapeStyle(Color.trouble) : AnyShapeStyle(.secondary))
    .frame(height: 16)
    .accessibilityElement(children: .combine)
  }
}
