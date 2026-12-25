import ZoneModel

/// A key the snap palette acts on.
public enum PaletteKey: Hashable, Sendable {
  case number(Int)
  case arrow(Direction)
  case confirm
  case cancel

  /// Keys 1 to 9 by their place, for keyboard layouts that type something else there.
  private static let numberRow: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]

  /// From a key press: its key code, what it types without modifiers, and whether Command, Control
  /// or Option is held.
  public init?(keyCode: UInt16, typed: String?, isChord: Bool) {
    guard !isChord else { return nil }
    switch keyCode {
    case 123: self = .arrow(.left)
    case 124: self = .arrow(.right)
    case 125: self = .arrow(.down)
    case 126: self = .arrow(.up)
    case 36, 76: self = .confirm
    case 53: self = .cancel
    default:
      if let number = typed.flatMap(Int.init), (1...9).contains(number) {
        self = .number(number)
      } else if let place = Self.numberRow.firstIndex(of: keyCode) {
        self = .number(place + 1)
      } else {
        return nil
      }
    }
  }
}
