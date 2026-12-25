import Arranging
import DesktopKit
import SwiftUI
import ZoneModel

/// Each display drawn where it stands among the others, with the zones of its layout. With several,
/// one of them is the chosen one, which the rest of the page is about.
struct DisplayPictures: View {
  private static let widest = (alone: 644.0, together: 780.0)
  private static let tallest = 190.0
  private static let gap = 18.0
  private static let caption = (alone: 28.0, together: 46.0)
  private static let ring = 3.0

  let arranger: Arranger
  let chosen: DisplayID?
  let choose: (DisplayID) -> Void

  @State private var showsKeyboardRing = false

  private var displays: [Display] { arranger.displays }
  private var hasSeveral: Bool { displays.count > 1 }

  var body: some View {
    let map = DisplayMap(
      displays.map(\.bounds), width: hasSeveral ? Self.widest.together : Self.widest.alone,
      height: Self.tallest, gap: Self.gap,
      caption: hasSeveral ? Self.caption.together : Self.caption.alone)
    VStack(spacing: 10) {
      ZStack(alignment: .topLeading) {
        ForEach(Array(zip(displays, map.frames)), id: \.0.id) { display, frame in
          cell(of: display, size: CGSize(width: frame.width, height: frame.height))
            .offset(x: frame.x - Self.gap / 2, y: frame.y)
        }
      }
      .frame(width: map.width, height: map.height, alignment: .topLeading)
      if hasSeveral { PageNote("Pick a display, then the layout it should use.") }
    }
    .padding(.top, 24)
    .padding(.bottom, hasSeveral ? 16 : 14)
    .padding(.horizontal, 16)
    .frame(maxWidth: .infinity)
    .background(PageGrey.card, in: PageShape.card)
    .keyboardFocusable(hasSeveral, showsRing: $showsKeyboardRing)
    .onMoveCommand(perform: move)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Displays")
  }

  private func cell(of display: Display, size: CGSize) -> some View {
    let layout = arranger.layoutOutsideFullScreen(on: display)
    let isChosen = hasSeveral && display.id == chosen
    return Button {
      showsKeyboardRing = false
      choose(display.id)
    } label: {
      VStack(spacing: 0) {
        DesktopPicture(zones: layout.zones, display: display.id)
          .frame(width: size.width, height: size.height)
          .overlay {
            Rectangle().strokeBorder(Color.zoneAccent, lineWidth: Self.ring)
              .padding(-Self.ring - 1)
              .opacity(isChosen ? 1 : 0)
          }
        caption(of: display, using: layout, isChosen: isChosen)
          .frame(
            width: size.width + Self.gap - 4,
            height: hasSeveral ? Self.caption.together : Self.caption.alone, alignment: .bottom)
      }
      .frame(width: size.width + Self.gap)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .allowsHitTesting(hasSeveral)
    .help(hasSeveral ? display.name : "")
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(display.name), \(place(of: layout, on: display))")
    .accessibilityAddTraits(isChosen ? .isSelected : [])
    .accessibilityAddTraits(hasSeveral ? .isButton : [])
    .accessibilityRemoveTraits(hasSeveral ? [] : .isButton)
    .keyboardRing(showsKeyboardRing && isChosen, on: RoundedRectangle(cornerRadius: 4))
    .settingsRow(.display(display), on: RoundedRectangle(cornerRadius: 4))
  }

  @ViewBuilder private func caption(
    of display: Display, using layout: ZoneModel.Layout, isChosen: Bool
  ) -> some View {
    let place = place(of: layout, on: display)
    if hasSeveral {
      VStack(spacing: 1) {
        Text(display.name).fontWeight(isChosen ? .semibold : .regular)
        Text(place).font(.callout).foregroundStyle(.secondary)
      }
      .lineLimit(1)
    } else {
      Text(place).fontWeight(.medium).lineLimit(1)
    }
  }

  private func place(of layout: ZoneModel.Layout, on display: Display) -> String {
    arranger.spaceWithOwnLayout(on: display) == nil
      ? layout.name : LayoutsText.inThisSpace(layout.name)
  }

  private func move(_ direction: MoveCommandDirection) {
    showsKeyboardRing = true
    let ids = displays.leftToRight.map(\.id)
    guard let now = chosen.flatMap(ids.firstIndex) else { return }
    let next: Int
    switch direction {
    case .left, .up: next = now - 1
    case .right, .down: next = now + 1
    @unknown default: return
    }
    if ids.indices.contains(next) { choose(ids[next]) }
  }
}
