import Arranging
import SwiftUI
import ZoneModel

/// A small map of the display with its zones, and the quick buttons under it.
struct PaletteView: View {
  private static let width = 360.0
  private static let tallestMap = 220.0
  /// The smallest part of the map that still holds a readable number.
  private static let numberSpace = 16.0

  let layoutName: String
  /// The map is a small copy of it.
  let usableArea: ScreenRect
  /// In the order of their numbers, where they are in `usableArea`.
  let zones: [ScreenRect]
  let highlight: PaletteChoice
  let choose: (PaletteChoice) -> Void

  var body: some View {
    VStack(spacing: 12) {
      HStack(alignment: .firstTextBaseline) {
        Text("Snap Window")
          .font(.headline)
          .accessibilityAddTraits(.isHeader)
        Spacer()
        Text(layoutName)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      map
      HStack(spacing: 6) {
        ForEach(SnapPalette.parts, id: \.self) { part in partButton(part) }
      }
    }
    .padding(16)
    .frame(width: Self.width + 32)
    .glassEffect(.regular, in: .rect(cornerRadius: 24, style: .continuous))
    // Glass and controls dim in an app that is not active, as Zonewright is not.
    .environment(\.appearsActive, true)
    // The panel opens over an app that stays in front, so VoiceOver is told of it.
    .onAppear {
      AccessibilityNotification.Announcement(
        "Snap Window, \(layoutName). \(spokenName(of: highlight))"
      ).post()
    }
    .onChange(of: highlight) {
      AccessibilityNotification.Announcement(spokenName(of: highlight)).post()
    }
  }

  private var map: some View {
    let scale = min(Self.width / usableArea.width, Self.tallestMap / usableArea.height)
    let drawn = { (rect: ScreenRect) in
      CGRect(
        x: (rect.x - usableArea.x) * scale, y: (rect.y - usableArea.y) * scale,
        width: rect.width * scale, height: rect.height * scale)
    }
    let frames = zones.map(drawn)
    let free = zones.indices.map {
      zones.uncoveredPart(at: $0, atLeast: Self.numberSpace / scale).map(drawn)
    }
    let covered = zones.indices.filter { free[$0] == nil }
    return ZStack(alignment: .topLeading) {
      Rectangle().fill(.primary.opacity(0.05))
      ForEach(zones.stackingOrder, id: \.self) { index in
        zoneButton(
          index + 1, frame: frames[index], numberFrame: free[index],
          liesOverAnother: zones.stackingOrder.prefix { $0 != index }
            .contains { zones[$0].overlap(with: zones[index]) > 0 })
      }
      ZoneOutlines(zones: frames)
        .allowsHitTesting(false)
      ForEach(covered, id: \.self) { index in
        // Tags of zones that share a corner stand side by side.
        let before = covered.count { $0 < index && frames[$0].origin == frames[index].origin }
        coveredTag(index + 1)
          .offset(
            x: frames[index].minX + Double(before) * Self.numberSpace, y: frames[index].minY)
      }
    }
    .frame(width: usableArea.width * scale, height: usableArea.height * scale)
    .accessibilityElement(children: .contain)
  }

  private func zoneButton(
    _ number: Int, frame: CGRect, numberFrame: CGRect?, liesOverAnother: Bool
  ) -> some View {
    let choice = PaletteChoice.zone(number)
    return PaletteButton(
      name: spokenName(of: choice), isHighlighted: highlight == choice, shape: Rectangle(),
      isSolid: liesOverAnother
    ) {
      choose(choice)
    } label: {
      ZStack(alignment: .topLeading) {
        Color.clear
        if let numberFrame {
          numberText(number, in: numberFrame.size)
            .offset(x: numberFrame.minX - frame.minX, y: numberFrame.minY - frame.minY)
        }
      }
      .frame(width: frame.width, height: frame.height)
    }
    // They are drawn by size and read by number.
    .accessibilitySortPriority(Double(-number))
    .offset(x: frame.minX, y: frame.minY)
  }

  /// The number of a zone that the ones above it hide, on top of them all so it can be clicked.
  private func coveredTag(_ number: Int) -> some View {
    let choice = PaletteChoice.zone(number)
    let size = CGSize(width: Self.numberSpace, height: Self.numberSpace)
    return PaletteButton(
      name: spokenName(of: choice), isHighlighted: highlight == choice, shape: Rectangle(),
      isSolid: true
    ) {
      choose(choice)
    } label: {
      numberText(number, in: size)
        .border(.primary.opacity(0.45), width: 1)
    }
    // VoiceOver has the button of the zone itself.
    .accessibilityHidden(true)
  }

  private func numberText(_ number: Int, in size: CGSize) -> some View {
    Text(number, format: .number)
      .font(
        .system(size: min(26, size.height * 0.5, size.width * 0.6), weight: .semibold)
          .monospacedDigit()
      )
      .frame(width: size.width, height: size.height)
  }

  private func partButton(_ part: DisplayPart) -> some View {
    let choice = PaletteChoice.part(part)
    return PaletteButton(
      name: spokenName(of: choice), isHighlighted: highlight == choice,
      shape: RoundedRectangle(cornerRadius: 10, style: .continuous)
    ) {
      choose(choice)
    } label: {
      VStack(spacing: 4) {
        Image(systemName: part.symbol)
          .font(.title2)
        Text(part.caption)
          .font(.caption)
      }
      .frame(maxWidth: .infinity)
      .padding(.vertical, 7)
    }
    .help(spokenName(of: choice))
  }

  private func spokenName(of choice: PaletteChoice) -> String {
    switch choice {
    case .zone(let number): "Zone \(number)"
    case .part(let part): part.name
    }
  }
}

private struct PaletteButton<Outline: Shape, Label: View>: View {
  let name: String
  let isHighlighted: Bool
  let shape: Outline
  /// Keeps a highlight below from showing through.
  var isSolid = false
  let action: () -> Void
  @ViewBuilder let label: Label
  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      label
        .foregroundStyle(
          isHighlighted ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary)
        )
        .background {
          if isHighlighted {
            shape.fill(Color.zoneAccent)
          } else {
            ZStack {
              if isSolid { shape.fill(Color(nsColor: .windowBackgroundColor)) }
              shape.fill(.primary.opacity(isHovered ? 0.14 : 0.06))
            }
          }
        }
        .contentShape(shape)
    }
    .buttonStyle(.plain)
    .onHover { isHovered = $0 }
    .accessibilityLabel(name)
    .accessibilityAddTraits(isHighlighted ? .isSelected : [])
  }
}
