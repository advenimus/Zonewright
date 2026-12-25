public enum ScreenEdge: Hashable, Sendable, CaseIterable {
  case left
  case right
  case top
  case bottom
}

extension ScreenRect {
  /// The same size, moved so that one of its edges lies on that edge of another rectangle. In the
  /// other direction it lines up with its top or left.
  public func moved(to edge: ScreenEdge, of other: ScreenRect) -> ScreenRect {
    switch edge {
    case .left, .top: moved(toOriginOf: other)
    case .right:
      ScreenRect(left: other.right - width, top: other.y, width: width, height: height)
    case .bottom:
      ScreenRect(left: other.x, top: other.bottom - height, width: width, height: height)
    }
  }
}
