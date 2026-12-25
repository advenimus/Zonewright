import SwiftUI
import ZoneModel

/// A layout as a large picture with its name. A click uses it, the pencil edits it, and the rest is in
/// a menu that shows under the pointer and on a secondary click.
struct LayoutCard<MenuItems: View>: View {
  /// No flatter than this, so that a row of cards for a tall display is not all height.
  private static var narrowest: Double { 2.1 }

  let layout: ZoneModel.Layout
  /// Of the display the layout is for: width over height.
  let shape: Double
  let isUsed: Bool
  /// The shortcut that switches to it, if it has one.
  var keys: String?
  let use: () -> Void
  let edit: () -> Void
  /// Takes it a number of places on in the order, for VoiceOver. Nil where the order is fixed.
  var move: ((Int) -> Void)?
  @ViewBuilder let menu: () -> MenuItems
  @State private var isHovered = false

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Button(action: use) {
        FittedLayoutPicture(zones: layout.zones, lit: isUsed ? .all : .none, shape: shape)
          .aspectRatio(max(shape, Self.narrowest), contentMode: .fit)
          .padding(12)
          .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .help("Use \(layout.name)")
      .accessibilityLabel("Use \(layout.name)")
      .accessibilityValue(EditorText.zoneCount(layout.zones.count))
      .accessibilityAddTraits(isUsed ? .isSelected : [])
      .accessibilityActions {
        menu()
        if let move {
          Button("Move earlier") { move(-1) }
          Button("Move later") { move(1) }
        }
      }
      name
    }
    .background(isHovered ? PageGrey.raisedCard : .card, in: PageShape.card)
    .overlay {
      PageShape.card.strokeBorder(Color.zoneAccent, lineWidth: 2)
        .opacity(isUsed ? 1 : 0)
        .allowsHitTesting(false)
    }
    .overlay(alignment: .topTrailing) {
      if isHovered {
        DotsMenu("More for \(layout.name)", isOnPicture: true, content: menu).padding(6)
      }
    }
    .onHover { isHovered = $0 }
    .contextMenu(menuItems: menu)
  }

  private var name: some View {
    HStack(spacing: 6) {
      if isUsed {
        Image(systemName: "checkmark.circle.fill")
          .foregroundStyle(Color.zoneAccent)
          .accessibilityHidden(true)
      }
      Text(layout.name)
        .fontWeight(isUsed ? .semibold : .regular)
        .lineLimit(1)
        .help(layout.name)
        .accessibilityHidden(true)
      Spacer(minLength: 2)
      if let keys { KeysText(keys) }
      Button("Edit \(layout.name)", systemImage: "pencil", action: edit)
        .buttonStyle(.quiet)
        .help("Edit")
    }
    .padding(.leading, 12)
    .padding(.trailing, 6)
    .padding(.bottom, 7)
  }
}

/// A layout in the shape of a display, as large as fits and in the middle.
struct FittedLayoutPicture: View {
  let zones: [Zone]
  var lit = LitZones.none
  let shape: Double

  var body: some View {
    GeometryReader { area in
      let size = area.size.fitting(shape: shape)
      LayoutPicture(zones: zones, lit: lit)
        .frame(width: size.width, height: size.height)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
}
