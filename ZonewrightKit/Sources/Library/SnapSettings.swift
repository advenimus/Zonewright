import ZoneModel

/// A key that can be held while dragging a window.
public enum DragKey: String, CaseIterable, Sendable {
  case shift
  case control
  case option
  case command
  case function
}

/// What the person chose about how windows snap.
public struct SnapSettings: Hashable, Sendable {
  public static let opacityRange = 0.3...1.0
  private static let usualOpacity = 0.85

  /// Shows the zones. The two keys are never the same: choosing the other one's key swaps them.
  public var snapKey = DragKey.shift {
    didSet { if spanKey == snapKey { spanKey = oldValue } }
  }
  /// Held with the snap key, makes one window cover several zones.
  public var spanKey = DragKey.control {
    didSet { if snapKey == spanKey { snapKey = oldValue } }
  }
  /// Whether a window dragged to an edge or corner of a display snaps there with no key held.
  public var snapsAtEdges = true
  /// Whether a snapped window that is dragged away gets its earlier size back.
  public var restoresSize = true
  /// Whether resting on the divider between two snapped windows offers to resize both.
  public var showsDividers = true
  public var highlightOpacity = usualOpacity {
    didSet {
      highlightOpacity =
        highlightOpacity.isFinite
        ? min(max(highlightOpacity, Self.opacityRange.lowerBound), Self.opacityRange.upperBound)
        : Self.usualOpacity
    }
  }
  public var spacing = Spacing()
  /// Whether the trackpad ticks when a dragged window gets a new target.
  public var ticks = true

  public init() {}
}
