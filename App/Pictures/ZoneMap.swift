import SwiftUI
import ZoneModel

/// A zone as a map draws it, for what is put on it.
struct MapZone {
  let zone: Zone
  /// Counted from 1.
  let number: Int
  /// The room there is, which is less than the zone where another lies over it.
  let room: CGSize
}

/// The zones of a display in small, over whatever is behind. Each is a button when there is something
/// to pick them for. The one under the pointer is lit, unless whoever hears of the pointer lights it.
struct ZoneMap<Mark: View>: View {
  let zones: [Zone]
  var lit: Set<ZoneID> = []
  /// Lit less than the others, as for a zone that is about to be left.
  var softlyLit: Set<ZoneID> = []
  /// How grey a zone is that is not lit.
  var restingOpacity = 0.0
  var litOpacity = 0.92
  /// Hears where the pointer goes, each time it moves. Then only `lit` says what is lit, as when the
  /// arrow keys choose zones too.
  var point: ((ZoneID?) -> Void)?
  /// Nil for a picture that does nothing.
  let pick: ((ZoneID) -> Void)?
  @ViewBuilder let mark: (MapZone) -> Mark
  @State private var pointed: ZoneID?

  var body: some View {
    GeometryReader { area in
      // Before its first layout a view can have no size.
      if let canvas = try? ScreenRect(
        x: 0, y: 0, width: area.size.width, height: area.size.height)
      {
        map(zones.map { $0.frame(in: canvas) })
      }
    }
  }

  private func map(_ frames: [ScreenRect]) -> some View {
    let order = frames.stackingOrder
    return ZStack(alignment: .topLeading) {
      ForEach(order, id: \.self) { index in
        let below = order.prefix { $0 != index }
          .filter { frames[$0].overlap(with: frames[index]) > 0 }
        cell(
          index, frame: CGRect(frames[index]), room: frames.room(at: index),
          coversLit: below.contains { isLit(zones[$0].id) })
      }
      ZoneOutlines(zones: frames.map(CGRect.init))
        .allowsHitTesting(false)
    }
  }

  @ViewBuilder private func cell(
    _ index: Int, frame: CGRect, room: CGRect, coversLit: Bool
  ) -> some View {
    let zone = zones[index]
    let content = ground(of: zone.id, coversLit: coversLit)
      .overlay(alignment: .topLeading) {
        mark(MapZone(zone: zone, number: index + 1, room: room.size))
          .foregroundStyle(
            isLit(zone.id) ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary)
          )
          .frame(width: room.width, height: room.height)
          .offset(x: room.minX - frame.minX, y: room.minY - frame.minY)
      }
      .frame(width: frame.width, height: frame.height)
    if let pick {
      Button {
        pick(zone.id)
      } label: {
        content.contentShape(.rect)
      }
      .buttonStyle(.plain)
      .onContinuousHover { phase in
        switch phase {
        case .active: pointed = zone.id
        case .ended: if pointed == zone.id { pointed = nil }
        }
        point?(pointed)
      }
      .offset(x: frame.minX, y: frame.minY)
      .accessibilityLabel(EditorText.zone(index + 1, name: zone.name))
      .accessibilityAddTraits(lit.contains(zone.id) ? .isSelected : [])
      // They are drawn by size and read by number.
      .accessibilitySortPriority(Double(-index))
    } else {
      content
        .offset(x: frame.minX, y: frame.minY)
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder private func ground(of zone: ZoneID, coversLit: Bool) -> some View {
    if isFullyLit(zone) {
      Rectangle().fill(Color.zoneAccent.opacity(litOpacity))
    } else if softlyLit.contains(zone) {
      Rectangle().fill(Color.zoneAccent.opacity(litOpacity / 2))
    } else if coversLit {
      // Else it would look lit too.
      Rectangle().fill(PageGrey.page.opacity(litOpacity))
    } else {
      Rectangle().fill(.primary.opacity(restingOpacity))
    }
  }

  private func isFullyLit(_ zone: ZoneID) -> Bool {
    lit.contains(zone) || (point == nil && pointed == zone)
  }

  private func isLit(_ zone: ZoneID) -> Bool { isFullyLit(zone) || softlyLit.contains(zone) }
}

extension ZoneMap where Mark == ZoneMapNumber {
  /// Zones with their numbers.
  init(
    zones: [Zone], lit: Set<ZoneID> = [], restingOpacity: Double = 0, litOpacity: Double = 0.92,
    largestNumber: Double = 13, pick: ((ZoneID) -> Void)?
  ) {
    self.init(
      zones: zones, lit: lit, restingOpacity: restingOpacity, litOpacity: litOpacity, pick: pick
    ) { ZoneMapNumber($0, largest: largestNumber) }
  }
}

/// The number of a zone in a picture, as large as there is room for.
struct ZoneMapNumber: View {
  let zone: MapZone
  let largest: Double

  init(_ zone: MapZone, largest: Double) {
    self.zone = zone
    self.largest = largest
  }

  var body: some View {
    Text(zone.number, format: .number)
      .font(.system(size: size, weight: .semibold, design: .rounded))
      .fixedSize()
  }

  private var size: Double {
    max(min(largest, zone.room.height * 0.46, zone.room.width * 0.6), 1)
  }
}

extension [ScreenRect] {
  /// The smallest part of a zone that is worth a mark of its own.
  private static let smallestRoom = 12.0

  /// The part of a zone that no other lies over, or all of it when too little is left.
  fileprivate func room(at index: Int) -> CGRect {
    CGRect(uncoveredPart(at: index, atLeast: Self.smallestRoom) ?? self[index])
  }
}
