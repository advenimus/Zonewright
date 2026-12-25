import DesktopKit
import ZoneModel

/// The menu that macOS opens at a green button, and the clicks on the button.
struct SimulatedGreenMenu {
  var delay = Duration.milliseconds(700)

  /// Where Zonewright keeps the menu from opening.
  private(set) var heldBack: GreenButton?
  private(set) var clicks: [GreenButton: [ModifierKeys]] = [:]
  private var pressed: GreenButton?
  private var pointed: GreenButton?
  /// Since when the menu has been about to open.
  private var began: ContinuousClock.Instant?

  /// Once open, the menu stays until the next press.
  var isShown: Bool {
    began.map { .now - $0 >= delay } ?? false
  }

  mutating func holdBack(_ button: GreenButton?) {
    heldBack = button
    waitForMenu()
  }

  mutating func pointerMoved(onto button: GreenButton?) {
    guard button != pointed else { return }
    pointed = button
    waitForMenu()
  }

  mutating func pressed(_ button: GreenButton?) {
    began = nil
    heldBack = nil
    pressed = button
    pointed = button
    waitForMenu()
  }

  mutating func released(on button: GreenButton?, holding keys: ModifierKeys) {
    if let button, button == pressed, !isShown {
      clicks[button, default: []].append(keys)
      began = nil
    }
    pressed = nil
  }

  private mutating func waitForMenu() {
    guard !isShown else { return }
    began = pointed == nil || pointed == heldBack ? nil : began ?? .now
  }
}

extension SimulatedDesktop {
  /// How long the pointer rests on a green button before macOS opens its menu. A test that is not
  /// about that takes a long one, else it fails on a Mac that is too busy to be in time.
  public var greenMenuDelay: Duration {
    get { state.withLock(\.greenMenu.delay) }
    set { state.withLock { $0.greenMenu.delay = newValue } }
  }

  public func holdBackMenu(of button: GreenButton?) {
    state.withLock { $0.greenMenu.holdBack(button) }
  }

  /// The button whose menu is kept from opening.
  public var menuHeldBack: GreenButton? {
    state.withLock(\.greenMenu.heldBack)
  }

  public var isGreenButtonMenuShown: Bool {
    state.withLock(\.greenMenu.isShown)
  }

  /// The keys held at each click on the green button of a window, in order.
  public func greenButtonClicks(on window: WindowID) -> [ModifierKeys] {
    state.withLock { state in
      state.greenMenu.clicks.filter { $0.key.window == window }.flatMap(\.value)
    }
  }
}

extension SimulatedDesktop.State {
  /// Whatever its app would answer.
  func greenButton(at point: ScreenPoint) -> GreenButton? {
    guard let hit = window(at: point), hit.kind == .ordinary, hit.greenButton.contains(point)
    else { return nil }
    return GreenButton(window: hit.id, frame: hit.greenButton)
  }
}
