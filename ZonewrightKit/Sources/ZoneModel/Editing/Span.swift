/// The stretch a zone covers along one axis, in fractions.
struct Span: Hashable {
  var start: Double
  var end: Double

  var length: Double { end - start }

  /// Far below a point on any display, and above the error of adding fractions.
  static let tolerance = 1e-6

  func isClose(to other: Span) -> Bool {
    abs(start - other.start) < Self.tolerance && abs(end - other.end) < Self.tolerance
  }
}

extension FractionalRect {
  var columns: Span { Span(start: x, end: x + width) }
  var rows: Span { Span(start: y, end: y + height) }

  func isClose(to other: FractionalRect) -> Bool {
    columns.isClose(to: other.columns) && rows.isClose(to: other.rows)
  }

  // Subtracting two edges can round the smallest legal size down, even at the far edge.
  private static func edited(_ span: Span) -> (start: Double, length: Double) {
    guard span.length < tolerance, span.length >= tolerance - Double.ulpOfOne else {
      return (span.start, span.length)
    }
    if 1 - span.start < tolerance {
      let start = (1 - tolerance).nextDown
      return (start, 1 - start)
    }
    return (span.start, tolerance)
  }

  /// For spans that an edit has already held inside the display.
  init(columns: Span, rows: Span) {
    let horizontal = Self.edited(columns)
    let vertical = Self.edited(rows)
    do {
      try self.init(
        x: horizontal.start, y: vertical.start, width: horizontal.length, height: vertical.length)
    } catch {
      preconditionFailure("An edit left a zone that does not fit a display: \(error)")
    }
  }
}
