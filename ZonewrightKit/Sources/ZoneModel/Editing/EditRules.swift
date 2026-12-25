/// The edges of a zone that an edit takes hold of.
public struct ZoneEdges: OptionSet, Hashable, Sendable {
  public let rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  public static let left = ZoneEdges(rawValue: 1 << 0)
  public static let right = ZoneEdges(rawValue: 1 << 1)
  public static let top = ZoneEdges(rawValue: 1 << 2)
  public static let bottom = ZoneEdges(rawValue: 1 << 3)
}

/// A place on a display, in fractions of its usable area from the top-left corner.
public struct FractionalPoint: Hashable, Sendable {
  public let x: Double
  public let y: Double

  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }
}

/// A change of place, in fractions of the display's usable area.
public struct FractionalOffset: Hashable, Sendable {
  public let x: Double
  public let y: Double

  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }
}

/// A size, in fractions of the display's usable area.
public struct FractionalSize: Hashable, Sendable {
  public let width: Double
  public let height: Double

  public init(width: Double, height: Double) {
    self.width = width
    self.height = height
  }
}

/// Lines that split the display into equal columns and rows.
public struct SnapGrid: Hashable, Sendable {
  public let columns: Int
  public let rows: Int

  public init(columns: Int, rows: Int) {
    self.columns = max(columns, 1)
    self.rows = max(rows, 1)
  }
}

/// What holds an edit of zones in place.
public struct EditRules: Hashable, Sendable {
  /// No edit makes a zone smaller than this. Never nothing, as a zone must have a size.
  public let minimum: FractionalSize
  /// Nil when zones do not snap to a grid.
  public var grid: SnapGrid?
  /// How near another zone's edge, or the display's, draws a dragged edge to it.
  public var reach: FractionalSize

  public init(
    minimum: FractionalSize = FractionalSize(width: 0.02, height: 0.02), grid: SnapGrid? = nil,
    reach: FractionalSize = FractionalSize(width: 0, height: 0)
  ) {
    let least = 0.001
    self.minimum = FractionalSize(
      width: max(minimum.width, least), height: max(minimum.height, least))
    self.grid = grid
    self.reach = reach
  }

  /// The same smallest size, with nothing to snap to. For sizes given exactly.
  public var withoutSnapping: EditRules {
    EditRules(minimum: minimum)
  }
}
