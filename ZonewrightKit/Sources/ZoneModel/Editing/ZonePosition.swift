/// A common place for a zone on a display.
public enum ZonePosition: Hashable, Sendable, CaseIterable {
  case full
  case leftHalf, rightHalf, topHalf, bottomHalf
  case leftThird, middleThird, rightThird, leftTwoThirds, rightTwoThirds
  case topLeftQuarter, topRightQuarter, bottomLeftQuarter, bottomRightQuarter
  case middle
}

extension Layout {
  public func placingZone(_ id: ZoneID, at position: ZonePosition) -> Layout {
    changingZone(id) { $0.with(bounds: position.bounds) }
  }
}

extension ZonePosition {
  fileprivate var bounds: FractionalRect {
    let whole = Span(start: 0, end: 1)
    let firstHalf = Span(start: 0, end: 0.5)
    let secondHalf = Span(start: 0.5, end: 1)
    let oneThird = 1.0 / 3
    let twoThirds = 2.0 / 3
    let (columns, rows): (Span, Span) =
      switch self {
      case .full: (whole, whole)
      case .leftHalf: (firstHalf, whole)
      case .rightHalf: (secondHalf, whole)
      case .topHalf: (whole, firstHalf)
      case .bottomHalf: (whole, secondHalf)
      case .leftThird: (Span(start: 0, end: oneThird), whole)
      case .middleThird: (Span(start: oneThird, end: twoThirds), whole)
      case .rightThird: (Span(start: twoThirds, end: 1), whole)
      case .leftTwoThirds: (Span(start: 0, end: twoThirds), whole)
      case .rightTwoThirds: (Span(start: oneThird, end: 1), whole)
      case .topLeftQuarter: (firstHalf, firstHalf)
      case .topRightQuarter: (secondHalf, firstHalf)
      case .bottomLeftQuarter: (firstHalf, secondHalf)
      case .bottomRightQuarter: (secondHalf, secondHalf)
      case .middle: (Span(start: 0.25, end: 0.75), Span(start: 0.25, end: 0.75))
      }
    return FractionalRect(columns: columns, rows: rows)
  }
}
