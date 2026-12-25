import SwiftUI
import ZoneModel

/// A layout as a small picture with its name under it, for a row of them to choose from.
struct LayoutTile: View {
  let layout: ZoneModel.Layout
  /// Of the picture.
  let size: CGSize
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    Tile(name: layout.name, width: size.width, isChosen: isChosen, action: choose) {
      LayoutPicture(zones: layout.zones, lit: isChosen ? .all : .none)
        .frame(width: size.width, height: size.height)
    }
    .accessibilityValue(EditorText.zoneCount(layout.zones.count))
  }
}

/// The last tile of such a row, which makes a new layout.
struct NewLayoutTile: View {
  let size: CGSize
  let action: () -> Void

  var body: some View {
    Tile(name: "New", width: size.width, isChosen: false, action: action) {
      NewLayoutPicture(size: size)
    }
    .accessibilityLabel("New layout")
  }
}

/// Stands where the picture of the next layout will be.
struct NewLayoutPicture: View {
  let size: CGSize

  var body: some View {
    Rectangle()
      .strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
      .overlay { Image(systemName: "plus").font(.callout.weight(.semibold)) }
      .frame(width: size.width, height: size.height)
  }
}

/// A small picture with a name under it, as tiles show it.
struct TileLabel<Picture: View>: View {
  /// Around the picture and the name.
  static var inset: Double { 7 }

  let name: String
  /// The most that the name may take.
  let width: Double
  let isChosen: Bool
  @ViewBuilder let picture: Picture

  var body: some View {
    VStack(spacing: 6) {
      picture
      Text(name)
        .font(.callout)
        .fontWeight(isChosen ? .semibold : .regular)
        .lineLimit(1)
        .frame(maxWidth: width)
    }
    .padding(Self.inset)
  }
}

private struct Tile<Picture: View>: View {
  let name: String
  let width: Double
  let isChosen: Bool
  let action: () -> Void
  @ViewBuilder let picture: Picture
  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      TileLabel(name: name, width: width, isChosen: isChosen) { picture }
        .background(ground, in: .rect(cornerRadius: 10, style: .continuous))
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .onHover { isHovered = $0 }
    .help(name)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var ground: PageGrey {
    if isChosen { .raisedCard } else if isHovered { .card } else { .clear }
  }
}
