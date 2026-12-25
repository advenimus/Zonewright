import SwiftUI
import ZoneModel

extension Zone {
  /// Where the zone is in a picture of the display.
  func frame(in size: CGSize) -> CGRect {
    CGRect(
      x: bounds.x * size.width, y: bounds.y * size.height, width: bounds.width * size.width,
      height: bounds.height * size.height)
  }
}

extension CGSize {
  /// The largest size of a shape, given as width over height, that fits in this one.
  func fitting(shape: Double) -> CGSize {
    let width = min(width, height * shape)
    return CGSize(width: width.rounded(), height: (width / shape).rounded())
  }
}

extension CGRect {
  init(_ rect: ScreenRect) {
    self.init(x: rect.x, y: rect.y, width: rect.width, height: rect.height)
  }
}

extension ScreenRect {
  /// Width over height.
  var shape: Double { width / height }
}
