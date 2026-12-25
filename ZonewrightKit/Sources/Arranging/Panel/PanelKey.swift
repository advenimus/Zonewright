import ZoneModel

/// A key the menu bar panel acts on.
public enum PanelKey: Hashable, Sendable {
  case number(Int)
  case arrow(Direction)
  case confirm
  case cancel
  case editLayouts
  case settings
  case quit

  /// From a key press: its key code, what it types, and the keys held with it. A key that is held
  /// down repeats, which counts only for the arrows.
  public init?(keyCode: UInt16, typed: String?, held: KeyModifiers, isRepeat: Bool) {
    let chord = held.intersection([.command, .control, .option])
    guard let key = chord == .command ? Self(command: typed) : Self(keyCode, typed, held, chord)
    else { return nil }
    if isRepeat {
      guard case .arrow = key else { return nil }
    }
    self = key
  }

  private init?(command typed: String?) {
    switch typed?.lowercased() {
    case "e": self = .editLayouts
    case ",": self = .settings
    case "q": self = .quit
    default: return nil
    }
  }

  private init?(_ keyCode: UInt16, _ typed: String?, _ held: KeyModifiers, _ chord: KeyModifiers) {
    switch PaletteKey(keyCode: keyCode, typed: typed, isChord: !chord.isEmpty) {
    case .number(let number): self = .number(number)
    case .arrow(let direction): self = .arrow(direction)
    case .confirm: self = .confirm
    case .cancel: self = .cancel
    case nil:
      let (space, tab): (UInt16, UInt16) = (49, 48)
      if keyCode == space, chord.isEmpty {
        self = .confirm
      } else if keyCode == tab, chord.isEmpty {
        self = .arrow(held.contains(.shift) ? .up : .down)
      } else {
        return nil
      }
    }
  }
}
