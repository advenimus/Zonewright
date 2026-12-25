import DesktopKit
import ZoneModel

extension Arranger {
  /// Shorter than macOS waits before it opens its own menu there, so that ours comes first.
  private static let restBeforeOffering = Duration.milliseconds(200)
  /// How often a shown picker is checked against its window.
  private static let timeBetweenLooks = Duration.milliseconds(250)
  /// Wider than a button, so that a small stir after a click does not bring the picker up.
  private static let reachOfPress = 20.0
  /// As wide as a button. macOS counts from when the pointer came onto the button, however much it
  /// moves about there, so waiting for it to be still would let the menu of macOS come first.
  private static let reachOfRest = 14.0

  /// Places the picker's window as chosen, brings it to the front, and closes the picker.
  public func pickFromGreenPicker(_ choice: GreenPicker.Choice) async -> Outcome {
    guard let picker = greenPicker else { return .nothingToDo(.cancelled) }
    closeGreenPicker()
    let outcome = await perform(picker.command(for: choice))
    switch outcome {
    case .done, .adjusted: _ = await desktop.focus(picker.window)
    case .refused, .needsAccess, .nothingToDo: break
    }
    return outcome
  }

  /// The pointer left the picker. Over Zonewright's own windows nothing else tells of it.
  public func leaveGreenPicker(at point: ScreenPoint) {
    if greenPicker?.holds(point) == false { closeGreenPicker() }
  }

  /// Listens to the pointer only while the picker is on, as every move wakes Zonewright.
  func watchForGreenButtons() {
    let isNeeded = dragging.events != nil && offersZonesOnGreenButton
    if !isNeeded {
      greenButtons.pointerMoves?.cancel()
      greenButtons.pointerMoves = nil
      greenButtons.pressedAt = nil
      closeGreenPicker()
    } else if greenButtons.pointerMoves == nil {
      let moves = desktop.pointerMoves
      greenButtons.pointerMoves = Task { [weak self] in
        for await point in moves { self?.pointerMovedNearButtons(to: point) }
      }
    }
  }

  /// A press goes where it always would. The picker only makes way.
  func pressNearGreenButtons(at point: ScreenPoint) {
    greenButtons.pressedAt = point
    closeGreenPicker()
  }

  func closeGreenPicker() {
    greenButtons.rest?.cancel()
    greenButtons.rest = nil
    greenButtons.restingAt = nil
    greenButtons.look?.cancel()
    greenButtons.look = nil
    if greenPicker != nil {
      greenPicker = nil
      desktop.holdBackMenu(of: nil)
    }
  }

  private func pointerMovedNearButtons(to point: ScreenPoint) {
    if let pressed = greenButtons.pressedAt, point.distance(to: pressed) > Self.reachOfPress {
      greenButtons.pressedAt = nil
    }
    greenButtons.pointer = point
    if let picker = greenPicker {
      if picker.holds(point) { return }
      closeGreenPicker()
    }
    if let resting = greenButtons.restingAt, point.distance(to: resting) < Self.reachOfRest {
      return
    }
    greenButtons.restingAt = point
    greenButtons.rest?.cancel()
    greenButtons.rest = Task { [weak self] in await self?.offerZonesAtRest() }
  }

  /// A move too small to begin another rest can still take the pointer onto a button. So this asks
  /// where the pointer is now, and again if it has crept on while the app was answering.
  private func offerZonesAtRest() async {
    var asked: ScreenPoint?
    repeat {
      try? await Task.sleep(for: Self.restBeforeOffering)
      guard !Task.isCancelled, let point = greenButtons.pointer else { return }
      asked = point
      await offerZones(at: point)
    } while !Task.isCancelled && greenPicker == nil && greenButtons.pointer != asked
    if !Task.isCancelled { greenButtons.restingAt = nil }
  }

  private func offerZones(at point: ScreenPoint) async {
    guard greenButtons.pressedAt == nil, dividers.drag == nil, palette == nil,
      let button = await desktop.greenButton(at: point), !Task.isCancelled
    else { return }
    // Moves over Zonewright's own windows are not heard, so macOS is asked too. Both at once, as the
    // picker has to come before the menu of macOS.
    async let location = desktop.pointerLocation()
    let snapshot = await desktop.snapshot()
    let pointer = await location ?? greenButtons.pointer ?? point
    guard !Task.isCancelled, palette == nil, snapshot.access != .none,
      let window = snapshot.windows.first(where: { $0.id == button.window }),
      !library.ignores(window.app),
      let display = snapshot.displays.display(holding: button.frame),
      let layout = layout(for: display),
      let picker = GreenPicker(
        for: window, button: button.frame, on: display, zones: layout.zones),
      picker.holds(pointer)
    else { return }
    greenPicker = picker
    desktop.holdBackMenu(of: button)
    watch(picker)
  }

  private func watch(_ picker: GreenPicker) {
    greenButtons.look = Task { [weak self, desktop] in
      while !Task.isCancelled {
        try? await Task.sleep(for: Self.timeBetweenLooks)
        let window = await desktop.snapshot().windows.first { $0.id == picker.window }
        if window?.frame != picker.windowFrame, !Task.isCancelled { self?.closeGreenPicker() }
      }
    }
  }
}
