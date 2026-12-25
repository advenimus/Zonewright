import SwiftUI

/// The outline of the selected zone, with a handle at each corner and, where there is room, each side.
struct SelectionFrame: View {
  private static let handle = 11.0
  /// A side shorter than this has no handle in its middle, and nor has one of a zone narrower than
  /// `roomForNumber` the other way, where the handle would cover its number.
  private static let roomForMiddleHandle = 44.0
  private static let roomForNumber = 34.0

  let frame: CGRect

  var body: some View {
    ZStack(alignment: .topLeading) {
      Rectangle()
        .strokeBorder(.white, lineWidth: 2)
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
      ForEach(handles.indices, id: \.self) { index in
        Circle()
          .fill(.white)
          .strokeBorder(Color.zoneAccent, lineWidth: 2.5)
          .frame(width: Self.handle, height: Self.handle)
          .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
          .offset(x: handles[index].x - Self.handle / 2, y: handles[index].y - Self.handle / 2)
      }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private var handles: [CGPoint] {
    var points = [
      CGPoint(x: frame.minX, y: frame.minY), CGPoint(x: frame.maxX, y: frame.minY),
      CGPoint(x: frame.minX, y: frame.maxY), CGPoint(x: frame.maxX, y: frame.maxY),
    ]
    if frame.width >= Self.roomForMiddleHandle, frame.height >= Self.roomForNumber {
      points += [CGPoint(x: frame.midX, y: frame.minY), CGPoint(x: frame.midX, y: frame.maxY)]
    }
    if frame.height >= Self.roomForMiddleHandle, frame.width >= Self.roomForNumber {
      points += [CGPoint(x: frame.minX, y: frame.midY), CGPoint(x: frame.maxX, y: frame.midY)]
    }
    return points
  }
}
