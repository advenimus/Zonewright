/// A display's usable area with the gap and margin that windows keep in it. Everything that gives a
/// window a part of a display asks here for its frame.
///
/// The area that is split into parts is the usable area without the margin, but half a gap larger on
/// every side. Each part then gives up half a gap on every side, so equal parts stay equal.
public struct SpacedArea: Hashable, Sendable {
  public let usableArea: ScreenRect
  public let spacing: Spacing

  public init(_ usableArea: ScreenRect, spacing: Spacing = Spacing()) {
    self.usableArea = usableArea
    self.spacing = spacing
  }

  /// What a window that fills the display takes.
  public var inner: ScreenRect { usableArea.shrunk(by: spacing.margin) }

  public func frame(of zone: Zone) -> ScreenRect {
    window(in: zone.frame(in: split))
  }

  /// The part that covers a share of the area, along one side.
  public func part(along side: Side, share: Double) -> ScreenRect {
    window(in: split.part(along: side, share: share))
  }

  public func part(_ third: Third) -> ScreenRect {
    window(in: split.part(third))
  }

  public func quarter(_ corner: Corner) -> ScreenRect {
    window(in: split.quarter(corner))
  }

  /// The same place and size, relative to another display.
  public func carry(_ frame: ScreenRect, to destination: SpacedArea) -> ScreenRect {
    destination.window(in: part(around: frame).carried(from: split, to: destination.split))
  }

  /// The area that is split into parts.
  var split: ScreenRect { part(around: inner) }

  /// The part a window with this frame stands for.
  func part(around frame: ScreenRect) -> ScreenRect {
    ScreenRect(
      left: frame.x - gapBefore, top: frame.y - gapBefore, width: frame.width + spacing.gap,
      height: frame.height + spacing.gap)
  }

  /// The room for a window in a part. One thinner than the gap still gets a point.
  private func window(in part: ScreenRect) -> ScreenRect {
    ScreenRect(
      left: min(part.x + gapBefore, part.right - 1), top: min(part.y + gapBefore, part.bottom - 1),
      width: max(part.width - spacing.gap, 1), height: max(part.height - spacing.gap, 1))
  }

  /// The share of the gap to the left of a window and above it. The rest is on its other sides, so
  /// that an odd gap is in whole points too.
  private var gapBefore: Double { (spacing.gap / 2).rounded(.down) }
}

extension ScreenRect {
  fileprivate func shrunk(by margin: Double) -> ScreenRect {
    ScreenRect(
      left: x + margin, top: y + margin, width: max(width - 2 * margin, 1),
      height: max(height - 2 * margin, 1))
  }

  /// The same size, inside the area less a margin where it fits there, and otherwise inside the area.
  public func moved(inside area: ScreenRect, margin: Double) -> ScreenRect {
    moved(inside: area.shrunk(by: margin)).moved(inside: area)
  }
}
