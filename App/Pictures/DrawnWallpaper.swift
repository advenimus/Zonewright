import SwiftUI

/// A calm morning or night over hills. It stands in for a wallpaper that cannot be read, and is the
/// desktop of pictures that are of no display.
struct DrawnWallpaper: View {
  private struct Shades {
    let sky: [Color]
    let sun: Color
    /// From the farthest to the nearest.
    let hills: [Color]
  }

  private static let day = Shades(
    sky: [Color(0x8DBBD8), Color(0xBFDCE6), Color(0xF0E2CC), Color(0xF6CFA6)],
    sun: Color(0xFFF6E3),
    hills: [Color(0x9DBDC4), Color(0x7CA5AF), Color(0x5B8894), Color(0x3F6D7B), Color(0x2B5462)])
  private static let night = Shades(
    sky: [Color(0x0F1A2C), Color(0x1D3A55), Color(0x4E6C80), Color(0xC08F6E)],
    sun: Color(0xF3C9A2),
    hills: [Color(0x3F5F72), Color(0x2B4A5E), Color(0x1D3749), Color(0x132737), Color(0x0B1926)])

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let shades = scheme == .dark ? Self.night : Self.day
    Canvas { context, size in
      context.fill(
        Path(CGRect(origin: .zero, size: size)),
        with: .linearGradient(
          Gradient(colors: shades.sky), startPoint: .zero,
          endPoint: CGPoint(x: 0, y: size.height * 0.62)))
      let sun = CGRect(
        x: size.width * 0.63, y: size.height * 0.24, width: size.height * 0.15,
        height: size.height * 0.15)
      context.fill(Path(ellipseIn: sun), with: .color(shades.sun.opacity(0.9)))
      for (index, shade) in shades.hills.enumerated() {
        context.fill(Self.hill(index, in: size), with: .color(shade))
      }
    }
    .accessibilityHidden(true)
  }

  /// Two waves on top of each other, lower and flatter the nearer the hill is.
  private static func hill(_ index: Int, in size: CGSize) -> Path {
    let nearness = Double(index)
    let middle = size.height * (0.46 + 0.115 * nearness)
    let swing = size.height * (0.085 - 0.008 * nearness)
    let step = max(size.width / 220, 1)
    return Path { path in
      path.move(to: CGPoint(x: 0, y: size.height))
      for x in stride(from: 0, through: size.width + step, by: step) {
        let along = x / size.width * 2
        let slow = sin(along * (2.1 + nearness * 0.7) + nearness * 1.9)
        let quick = 0.45 * sin(along * (5.3 + nearness) + nearness * 4.1)
        path.addLine(to: CGPoint(x: x, y: middle + swing * (slow + quick)))
      }
      path.addLine(to: CGPoint(x: size.width, y: size.height))
    }
  }
}

extension Color {
  /// From red, green and blue in one number, two hex digits each.
  fileprivate init(_ hex: UInt32) {
    self.init(
      .sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}

#Preview { DrawnWallpaper().frame(width: 480, height: 150) }
