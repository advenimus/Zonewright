import Foundation

/// The colour that marks zones and targets.
public enum AccentChoice: Equatable, Sendable {
  case system
  case preset(AccentPreset)
  case custom(RGB)

  private static let systemWord = "system"

  /// A preset's name, or a custom colour as `#RRGGBB`.
  public var stored: String {
    switch self {
    case .system: Self.systemWord
    case .preset(let preset): preset.rawValue
    case .custom(let color): color.hex
    }
  }

  public init?(stored: String) {
    if stored == Self.systemWord {
      self = .system
    } else if let preset = AccentPreset(rawValue: stored) {
      self = .preset(preset)
    } else if let color = RGB(hex: stored) {
      self = .custom(color)
    } else {
      return nil
    }
  }
}

public enum AccentPreset: String, CaseIterable, Sendable {
  case blue, purple, pink, red, orange, yellow, green, graphite

  public var color: RGB {
    switch self {
    case .blue: RGB(red: 0, green: 122, blue: 255)
    case .purple: RGB(red: 149, green: 61, blue: 150)
    case .pink: RGB(red: 247, green: 79, blue: 158)
    case .red: RGB(red: 224, green: 56, blue: 62)
    case .orange: RGB(red: 247, green: 130, blue: 27)
    case .yellow: RGB(red: 255, green: 199, blue: 38)
    case .green: RGB(red: 98, green: 186, blue: 70)
    case .graphite: RGB(red: 140, green: 140, blue: 140)
    }
  }
}

/// An sRGB colour.
public struct RGB: Equatable, Sendable {
  public let red: UInt8
  public let green: UInt8
  public let blue: UInt8

  public init(red: UInt8, green: UInt8, blue: UInt8) {
    self.red = red
    self.green = green
    self.blue = blue
  }

  init?(hex: String) {
    let digits = hex.dropFirst()
    guard hex.hasPrefix("#"), digits.count == 6, digits.allSatisfy(\.isHexDigit),
      let value = UInt32(digits, radix: 16)
    else { return nil }
    self.init(
      red: UInt8(value >> 16), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
  }

  var hex: String {
    let value = UInt32(red) << 16 | UInt32(green) << 8 | UInt32(blue)
    let digits = String(value, radix: 16, uppercase: true)
    return "#" + String(repeating: "0", count: 6 - digits.count) + digits
  }

  /// So light that white on it cannot be read.
  public var isLight: Bool {
    0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue) > 0.5
  }

  private func linear(_ channel: UInt8) -> Double {
    let value = Double(channel) / 255
    return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
  }
}
