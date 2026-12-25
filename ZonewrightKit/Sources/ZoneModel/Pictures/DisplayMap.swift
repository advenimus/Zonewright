/// Displays drawn as they stand to each other, all to one scale, set apart by a gap and with room
/// under each for a caption.
public struct DisplayMap: Equatable, Sendable {
  /// Of the pictures, in the order the displays were given and in whole points.
  public let frames: [ScreenRect]
  public let width: Double
  /// With the captions.
  public let height: Double

  /// The pictures fit in `width` and `height`. The captions, and a gap or a caption between a display
  /// and one under it, add to the height.
  public init(
    _ displays: [ScreenRect], width: Double, height: Double, gap: Double, caption: Double
  ) {
    guard let all = ScreenRect(around: displays) else {
      frames = []
      self.width = 0
      self.height = 0
      return
    }
    let before = displays.map { $0.countBefore(among: displays, sideways: true) }
    let above = displays.map { $0.countBefore(among: displays, sideways: false) }
    let gaps = Double(before.max() ?? 0) * gap
    let scale = min(max(width - gaps, 0) / all.width, height / all.height)
    frames = displays.indices.map { index in
      let display = displays[index]
      let left = (display.x - all.x) * scale + Double(before[index]) * gap
      let top = (display.y - all.y) * scale + Double(above[index]) * (gap + caption)
      return ScreenRect(
        left: left.rounded(), top: top.rounded(),
        width: (left + display.width * scale).rounded() - left.rounded(),
        height: (top + display.height * scale).rounded() - top.rounded())
    }
    self.width = frames.map(\.right).max() ?? 0
    self.height = (frames.map(\.bottom).max() ?? 0) + caption
  }
}

extension ScreenRect {
  /// How many displays stand in line to the left of this one, or above it.
  fileprivate func countBefore(among displays: [ScreenRect], sideways: Bool) -> Int {
    displays.filter { other in
      sideways
        ? other.right <= x && other.y < bottom && y < other.bottom
        : other.bottom <= y && other.x < right && x < other.right
    }
    .map { 1 + $0.countBefore(among: displays, sideways: sideways) }
    .max() ?? 0
  }
}
