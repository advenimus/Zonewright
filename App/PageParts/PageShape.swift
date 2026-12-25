import SwiftUI

/// What cards and groups on a page share. Zones and displays in pictures keep square corners.
enum PageShape {
  static let cornerRadius = 12.0
  static let card = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
}
