import SwiftUI
import ZoneModel

/// A zone's number, with its name where there is room, in the middle of a part of the canvas.
struct ZoneNumber: View {
  private static let largest = 64.0
  /// In a thin part the number is no larger than this, but still as large as fits.
  private static let largestInThin = 11.0
  private static let smallestPart = 7.0
  private static let nameHeight = 22.0

  let number: Int
  let name: String?
  let part: ScreenRect
  let isSelected: Bool

  /// How wide the number is drawn in a part of the canvas, or zero where it is left out.
  static func side(in part: ScreenRect) -> Double {
    let thinnest = min(part.width, part.height)
    guard thinnest >= smallestPart else { return 0 }
    return min(largest, max(thinnest * 0.42, min(thinnest, largestInThin)))
  }

  var body: some View {
    let side = Self.side(in: part)
    VStack(spacing: 0) {
      if side > 0 {
        Text(number, format: .number)
          .font(.system(size: side * 0.9, weight: .semibold, design: .rounded))
          .fixedSize()
        if let name, part.height >= side * 1.2 + Self.nameHeight {
          Text(name).fontWeight(.medium).lineLimit(1).padding(.horizontal, 6)
        }
      }
    }
    .foregroundStyle(isSelected ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
    .frame(width: part.width, height: part.height)
    .offset(x: part.x, y: part.y)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}
