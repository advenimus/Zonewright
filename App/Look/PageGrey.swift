import SwiftUI

/// One of the few greys that pages and pictures are drawn with. It follows light and dark, and is
/// stronger in Increase Contrast.
struct PageGrey: ShapeStyle {
  /// From 0 to 1, as is each opacity.
  private struct Shade {
    let white: Double
    let opacity: Double
  }

  private let light: Shade
  private let dark: Shade
  /// The opacity in Increase Contrast.
  private let strong: Double?

  private init(
    light: (white: Double, opacity: Double), dark: (white: Double, opacity: Double),
    strong: Double? = nil
  ) {
    self.light = Shade(white: light.white, opacity: light.opacity)
    self.dark = Shade(white: dark.white, opacity: dark.opacity)
    self.strong = strong
  }

  func resolve(in environment: EnvironmentValues) -> Color {
    let shade = environment.colorScheme == .dark ? dark : light
    let opacity =
      environment.colorSchemeContrast == .increased ? strong ?? shade.opacity : shade.opacity
    return Color(white: shade.white, opacity: opacity)
  }

  static let clear = PageGrey(light: (1, 0), dark: (0, 0))
  /// What a page of the window is on.
  static let page = PageGrey(light: (0.985, 1), dark: (0.125, 1))
  /// A card or a group of rows on a page.
  static let card = PageGrey(light: (0, 0.038), dark: (1, 0.055), strong: 0.09)
  /// A card under the pointer, or the chosen one of several.
  static let raisedCard = PageGrey(light: (0, 0.075), dark: (1, 0.11), strong: 0.18)
  static let hairline = PageGrey(light: (0, 0.09), dark: (1, 0.1), strong: 0.5)
  /// A zone in a small picture that is not in use.
  static let quietZone = PageGrey(light: (0, 0.2), dark: (1, 0.26), strong: 0.5)
  /// Lies between a wallpaper and what is drawn on it, so that it can be read on any picture.
  static let veil = PageGrey(light: (1, 0.5), dark: (0, 0.42), strong: 0.8)
  /// The veil where Reduce Transparency asks for nothing to show through.
  static let heavyVeil = PageGrey(light: (1, 0.92), dark: (0, 0.86))
}

extension Color {
  /// Marks what is wrong.
  static let trouble = Color(
    nsColor: NSColor(name: nil) { appearance in
      appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        ? NSColor(srgbRed: 1, green: 0.72, blue: 0.3, alpha: 1)
        : NSColor(srgbRed: 0.72, green: 0.38, blue: 0, alpha: 1)
    })
}
