import SwiftUI

/// The outlines of all zones as one shape, so an edge that two zones share is drawn once.
struct ZoneLines: Shape {
  let zones: [CGRect]

  func path(in rect: CGRect) -> Path {
    Path { path in path.addRects(zones) }
  }
}
