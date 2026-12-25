/// Cards of one size in rows, filled from the top left.
public struct CardRows: Equatable, Sendable {
  public let count: Int
  public let columns: Int

  public init(count: Int, columns: Int) {
    self.count = count
    self.columns = max(columns, 1)
  }

  /// How many cards fit beside each other when none may be narrower than `narrowest`. At least one.
  public static func columns(across width: Double, narrowest: Double, spacing: Double) -> Int {
    max(Int((width + spacing) / (narrowest + spacing)), 1)
  }

  /// The card an arrow key leads to, or nil when there is none that way. Left and right go on in the
  /// row before and after. Down into a shorter row goes to its last card.
  public func card(_ direction: Direction, from index: Int) -> Int? {
    guard (0..<count).contains(index) else { return nil }
    switch direction {
    case .left: return index > 0 ? index - 1 : nil
    case .right: return index + 1 < count ? index + 1 : nil
    case .up: return index >= columns ? index - columns : nil
    case .down:
      let isInLastRow = index / columns == (count - 1) / columns
      return isInLastRow ? nil : min(index + columns, count - 1)
    }
  }

  /// The card whose cell holds a point, measured from the top left of all the cards, which take
  /// `width` by `height`. The space between two cards belongs half to each, and what is past the last
  /// card belongs to that one. Nil outside.
  public func card(
    at point: ScreenPoint, width: Double, height: Double, spacing: Double
  ) -> Int? {
    guard count > 0, (0...width).contains(point.x), (0...height).contains(point.y) else {
      return nil
    }
    let rows = (count - 1) / columns + 1
    let place = { (at: Double, length: Double, parts: Int) in
      min(Int((at + spacing / 2) / ((length + spacing) / Double(parts))), parts - 1)
    }
    return min(place(point.y, height, rows) * columns + place(point.x, width, columns), count - 1)
  }
}
