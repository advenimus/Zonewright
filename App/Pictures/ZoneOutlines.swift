import SwiftUI

/// The hairlines that set zones apart. Increase Contrast makes them solid and wider.
struct ZoneOutlines: View {
  let zones: [CGRect]
  var opacity = 0.45
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    let isStrong = contrast == .increased
    ZoneLines(zones: zones)
      .stroke(.primary.opacity(isStrong ? 1 : opacity), lineWidth: isStrong ? 2 : 1)
  }
}
