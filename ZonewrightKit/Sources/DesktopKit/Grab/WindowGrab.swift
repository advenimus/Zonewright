import ZoneModel

/// Decides what becomes of each event of the main pointer button while windows can be dragged by any
/// part.
///
/// A press with the right keys is held back from its app until it is clear what it is. Once the
/// pointer moves it drags the window, and the app hears nothing of it. Without that it was a click,
/// which the app then gets. Nothing here waits for anything.
package struct WindowGrab: Sendable {
  package struct Decision: Hashable, Sendable {
    /// What the app gets first, of a press that was held back before.
    package var playedBack: [InputEvent] = []
    package var isPassedOn: Bool
    /// What to tell the reader of the input.
    package var news: [InputEvent] = []

    fileprivate static let passOn = Decision(isPassedOn: true)
    fileprivate static let holdBack = Decision(isPassedOn: false)
  }

  /// What a held back press went to, as far as is known.
  private enum Target {
    case unknown
    /// The desktop, a menu, a panel or a window of Zonewright itself.
    case nothingToMove
    case window(WindowID)
  }

  private struct Press {
    let number: Int
    let start: ScreenPoint
    let keys: ModifierKeys
    var target = Target.unknown

    var event: InputEvent { .pointerDown(at: start, holding: keys) }
    var click: [InputEvent] { [event, .pointerUp(at: start, holding: keys)] }
  }

  private enum Phase {
    case idle
    case pressed(Press)
    /// With the pointer last seen here.
    case dragging(at: ScreenPoint, holding: ModifierKeys)
  }

  package let keys: GrabKeys
  private var phase = Phase.idle
  private var presses = 0

  package init(with keys: GrabKeys) {
    self.keys = keys
  }

  /// Tells the press now held back from others. Nil when there is none.
  package var heldPress: Int? {
    if case .pressed(let press) = phase { press.number } else { nil }
  }

  package var isDragging: Bool {
    if case .dragging = phase { true } else { false }
  }

  package mutating func decide(on event: InputEvent) -> Decision {
    switch event {
    case .pointerDown(let point, let held): press(at: point, holding: held)
    case .pointerDragged(let point, let held): drag(to: point, holding: held)
    case .pointerUp(let point, let held): release(at: point, holding: held)
    case .dragCancelled, .windowGrabbed: .passOn
    }
  }

  /// Nil stands for a press on no window that could be moved. The answer may come late, and then
  /// counts only for the press it was asked for.
  package mutating func hear(window: WindowID?, under number: Int) {
    guard case .pressed(var press) = phase, press.number == number else { return }
    press.target = window.map(Target.window) ?? .nothingToMove
    phase = .pressed(press)
  }

  /// The button is up, though no release came, as when macOS had stopped asking for a while.
  package mutating func missRelease() -> Decision {
    defer { phase = .idle }
    switch phase {
    case .idle: return .passOn
    case .pressed(let press): return Decision(playedBack: press.click, isPassedOn: true)
    case .dragging(let point, let held):
      return Decision(isPassedOn: true, news: [.pointerUp(at: point, holding: held)])
    }
  }

  private mutating func press(at point: ScreenPoint, holding held: ModifierKeys) -> Decision {
    // The button cannot go down twice.
    var decision = missRelease()
    guard keys.match(held) else { return decision }
    presses += 1
    phase = .pressed(Press(number: presses, start: point, keys: held))
    decision.isPassedOn = false
    return decision
  }

  private mutating func drag(to point: ScreenPoint, holding held: ModifierKeys) -> Decision {
    let move = InputEvent.pointerDragged(to: point, holding: held)
    switch phase {
    case .idle: return .passOn
    case .dragging:
      phase = .dragging(at: point, holding: held)
      return Decision(isPassedOn: false, news: [move])
    case .pressed(let press):
      switch press.target {
      case .nothingToMove:
        phase = .idle
        return Decision(playedBack: [press.event], isPassedOn: true)
      case .window(let window) where point.isMoved(from: press.start):
        phase = .dragging(at: point, holding: held)
        let grabbed = InputEvent.windowGrabbed(window, at: press.start, holding: press.keys)
        return Decision(isPassedOn: false, news: [grabbed, move])
      case .unknown, .window: return .holdBack
      }
    }
  }

  private mutating func release(at point: ScreenPoint, holding held: ModifierKeys) -> Decision {
    // The pointer may have come this far since the last move.
    var decision = drag(to: point, holding: held)
    defer { phase = .idle }
    switch phase {
    case .idle: return decision
    case .pressed(let press): return Decision(playedBack: [press.event], isPassedOn: true)
    case .dragging:
      decision.news.append(.pointerUp(at: point, holding: held))
      return decision
    }
  }
}
