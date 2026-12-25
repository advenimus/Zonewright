import SwiftUI
import ZoneModel

/// A window at the left edge, and the half of the display it would take.
struct EdgesPicture: View {
  var body: some View {
    ZStack(alignment: .topLeading) {
      Rectangle().fill(PageGrey.quietZone)
      Rectangle().fill(Color.zoneAccent.opacity(0.75)).frame(width: 60)
      TinyWindow(size: CGSize(width: 46, height: 32)).offset(x: -10, y: 13)
    }
    .frame(width: 120, height: 52)
    .clipped()
  }
}

/// A window with the picker under its green button.
struct GreenButtonCardPicture: View {
  var body: some View {
    ZStack(alignment: .topLeading) {
      TinyWindow(size: CGSize(width: 104, height: 60), hasButtons: true).offset(y: 18)
      LayoutPicture(zones: Layout.threeColumns.zones, lit: litZone)
        .frame(width: 66, height: 22)
        .padding(5)
        .background(PageGrey.page, in: .rect(cornerRadius: 6, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 5, y: 2)
        .offset(x: 24, y: 30)
    }
    .frame(width: 120, height: 74, alignment: .topLeading)
  }

  private var litZone: LitZones {
    .only(Set(Layout.threeColumns.zones.dropFirst().prefix(1).map(\.id)))
  }
}

/// A window that a hand moves by its middle, and where it was.
struct DragAnywherePicture: View {
  private static let window = CGSize(width: 70, height: 46)

  var body: some View {
    ZStack(alignment: .topLeading) {
      RoundedRectangle(cornerRadius: 4, style: .continuous)
        .strokeBorder(.tertiary, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
        .frame(width: Self.window.width, height: Self.window.height)
        .offset(x: 6, y: 20)
      TinyWindow(size: Self.window).offset(x: 36, y: 8)
      Image(systemName: "hand.point.up.left.fill")
        .font(.system(size: 17))
        .foregroundStyle(Color.zoneAccent)
        .offset(x: 70, y: 32)
    }
    .frame(width: 120, height: 74, alignment: .topLeading)
  }
}

private struct TinyWindow: View {
  private static let lines = [0.7, 0.5, 0.6]

  let size: CGSize
  var hasButtons = false

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
    shape.fill(.background)
      .overlay(alignment: .topLeading) {
        VStack(alignment: .leading, spacing: 4) {
          if hasButtons {
            HStack(spacing: 3) {
              ForEach([Color.red, .yellow, .green], id: \.self) {
                Circle().fill($0).frame(width: 5, height: 5)
              }
            }
          }
          ForEach(Self.lines, id: \.self) { share in
            Capsule().fill(.tertiary).frame(width: size.width * share, height: 2.5)
          }
        }
        .padding(5)
      }
      .overlay { shape.strokeBorder(.primary.opacity(0.18), lineWidth: 0.5) }
      .frame(width: size.width, height: size.height)
      .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
  }
}
