import Arranging
import Library
import SwiftUI
import ZoneModel

/// The small picture of an action. Square zones, with where the window goes in the accent colour.
struct ActionPictureView: View {
  private static let size = CGSize(width: 46, height: 26)

  let picture: ActionPicture
  let arranger: Arranger
  var size = Self.size
  /// For a row of them, where whole layouts in the accent colour would shout.
  var isQuiet = false

  var body: some View {
    ZStack(alignment: .topLeading) { content }
      .frame(width: size.width, height: size.height)
      .accessibilityHidden(true)
  }

  @ViewBuilder private var content: some View {
    switch picture {
    case .zone(let number, let display): zone(number, on: display)
    case .place(let place, let start):
      ground
      box(place)
      if let start { outline(start) }
    case .step(let direction):
      ground
      box(Self.middle(toward: direction))
      symbol("arrow.\(direction.symbolName)").foregroundStyle(Color.onZoneAccent)
    case .swap(let direction):
      swap(direction)
    case .layout(let id):
      LayoutPicture(
        zones: arranger.library.layouts.first { $0.id == id }?.zones ?? [],
        lit: isQuiet ? .none : .all)
    case .scene(let id):
      LayoutPicture(zones: zones(ofScene: id), lit: isQuiet ? .none : .all)
    case .symbol(let name):
      ground
      symbol(name)
    }
  }

  private var ground: some View {
    Rectangle().fill(PageGrey.quietZone)
  }

  private func symbol(_ name: String) -> some View {
    Image(systemName: name)
      .font(.system(size: size.height * 0.46, weight: .semibold))
      .frame(width: size.width, height: size.height)
  }

  private func box(_ part: CGRect) -> some View {
    Rectangle()
      .fill(Color.zoneAccent)
      .frame(width: part.width * size.width, height: part.height * size.height)
      .offset(x: part.minX * size.width, y: part.minY * size.height)
  }

  /// Where the window was.
  private func outline(_ part: CGRect) -> some View {
    Rectangle()
      .strokeBorder(.white, style: StrokeStyle(lineWidth: 1, dash: [2.5, 2]))
      .frame(width: part.width * size.width, height: part.height * size.height)
      .offset(x: part.minX * size.width, y: part.minY * size.height)
  }

  /// A layout without the zone still says its number, which works in other layouts.
  @ViewBuilder private func zone(_ number: Int, on display: DisplayID?) -> some View {
    let zones = layout(on: display)?.zones ?? []
    if zones.indices.contains(number - 1) {
      LayoutPicture(zones: zones, lit: .only([zones[number - 1].id]))
    } else {
      Rectangle().strokeBorder(PageGrey.quietZone, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
      Text(number, format: .number)
        .font(.system(size: size.height * 0.5, weight: .semibold, design: .rounded))
        .foregroundStyle(.secondary)
        .frame(width: size.width, height: size.height)
    }
  }

  @ViewBuilder private func swap(_ direction: Direction) -> some View {
    let isSideways = direction == .left || direction == .right
    let parts =
      isSideways ? AnyLayout(HStackLayout(spacing: 1)) : AnyLayout(VStackLayout(spacing: 1))
    parts {
      Rectangle().fill(Color.zoneAccent)
      ground
    }
    .rotationEffect(.degrees(direction == .right || direction == .down ? 180 : 0))
    symbol(isSideways ? "arrow.left.arrow.right" : "arrow.up.arrow.down")
  }

  private func layout(on display: DisplayID?) -> ZoneModel.Layout? {
    if let display { return arranger.library.layout(for: display) }
    return arranger.displays.first.map(arranger.layoutOutsideFullScreen)
  }

  private func zones(ofScene id: SceneID) -> [Zone] {
    let scene = arranger.library.scene(id)
    return scene.flatMap { SceneMap.maps(of: $0, on: arranger.displays).first?.zones } ?? []
  }

  private static func middle(toward direction: Direction) -> CGRect {
    switch direction {
    case .left, .right: CGRect(x: 1.0 / 3, y: 0, width: 1.0 / 3, height: 1)
    case .up, .down: CGRect(x: 0, y: 1.0 / 3, width: 1, height: 1.0 / 3)
    }
  }
}

extension Direction {
  fileprivate var symbolName: String {
    switch self {
    case .left: "left"
    case .right: "right"
    case .up: "up"
    case .down: "down"
    }
  }
}
