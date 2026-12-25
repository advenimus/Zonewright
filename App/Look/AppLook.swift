import Library
import Observation
import SwiftUI

/// How Zonewright looks now. One for the whole app, as its windows, panels and previews all draw
/// from it.
@MainActor
@Observable
final class AppLook {
  static let shared = AppLook()

  var settings = Preferences().look
}

extension Color {
  /// Marks zones and targets.
  @MainActor static var zoneAccent: Color {
    Color(AppLook.shared.settings.accent)
  }

  /// Text on `zoneAccent`.
  @MainActor static var onZoneAccent: Color {
    AppLook.shared.settings.accent.color?.isLight == true ? .black : .white
  }

  init(_ accent: AccentChoice) {
    self = accent.color.map(Color.init) ?? .accentColor
  }

  init(_ color: RGB) {
    self.init(
      .sRGB, red: Double(color.red) / 255, green: Double(color.green) / 255,
      blue: Double(color.blue) / 255)
  }
}

extension AccentChoice {
  /// Nil for the system's own accent.
  fileprivate var color: RGB? {
    switch self {
    case .system: nil
    case .preset(let preset): preset.color
    case .custom(let color): color
    }
  }
}
