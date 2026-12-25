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

  /// For spans that an edit has already held inside the display.
  init(columns: Span, rows: Span) {
    do {
      try self.init(
        x: columns.start, y: rows.start, width: columns.length, height: rows.length)
    } catch {
      preconditionFailure("An edit left a zone that does not fit a display: \(error)")
    }
  }
}
