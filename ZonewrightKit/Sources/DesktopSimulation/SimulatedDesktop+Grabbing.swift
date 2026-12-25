import DesktopKit
import Foundation
import ZoneModel

/// What stands between the pointer button and the apps while windows can be dragged by any part.
struct SimulatedGrab {
  let reader: UUID
  var decisions: WindowGrab
  var leftAlone: Set<AppID>
}

/// Which window a press that was held back went to.
struct GrabAnswer {
  let press: Int
  let window: WindowID?
}

/// Windows dragged by any part.
extension SimulatedDesktop {
  func grabWindows(with keys: GrabKeys?, except apps: Set<AppID>, for reader: UUID) {
    let heard: [(InputFeed, InputEvent)] = state.withLock { state in
      guard state.grab?.decisions.keys != keys else {
        state.grab?.leftAlone = apps
        return []
      }
      let ended = state.grab?.decisions.missRelease().news ?? []
      state.grab = keys.map {
        SimulatedGrab(reader: reader, decisions: WindowGrab(with: $0), leftAlone: apps)
      }
      return state.inputReaders[reader].map { reader in ended.map { (reader.feed, $0) } } ?? []
    }
    for (feed, event) in heard { feed.send(event) }
  }

  /// The button goes up, but nothing hears of it at the time, as when macOS had switched the event
  /// tap off.
  public func missRelease() {
    let heard: [(InputFeed, InputEvent)] = state.withLock { state in
      state.letGoOfButton()
      guard let decision = state.grab?.decisions.missRelease() else { return [] }
      return state.carryOut(decision)
    }
    for (feed, event) in heard { feed.send(event) }
  }

  /// Leaves open which window was pressed, until `answerGrab`.
  public func holdGrabAnswers() {
    state.withLock { $0.areGrabAnswersHeld = true }
  }

  /// Tells which window a press with the grab keys held went to, the earliest one still open.
  public func answerGrab() {
    state.withLock { $0.answerGrab() }
  }

  /// The pointer events that apps were given, in order.
  public var heardByApps: [InputEvent] {
    state.withLock(\.heardByApps)
  }

  public func moveHeld(_ window: WindowID, to origin: ScreenPoint) async -> PlacementResult {
    let app = state.withLock { state in
      state.heldMoves.append(origin)
      return state.windows.first { $0.id == window }?.app
    }
    await waitWhileHeldUp(app)
    return state.withLock { $0.moveHeld(window, to: origin) }
  }

  /// What was asked of grabbed windows, in order.
  public var heldMoves: [ScreenPoint] {
    state.withLock(\.heldMoves)
  }
}

extension SimulatedDesktop.State {
  /// Lets an event through to its app unless it is held back. Returns what the readers hear.
  mutating func handle(_ event: InputEvent) -> [(InputFeed, InputEvent)] {
    guard let decision = grab?.decisions.decide(on: event) else { return deliver(event) }
    if case .pointerDown(let point, _) = event, let press = grab?.decisions.heldPress {
      let window = window(at: point).flatMap { $0.kind == .ordinary ? $0 : nil }
      let isLeftAlone = window?.app.flatMap { grab?.leftAlone.contains($0) } == true
      grabAnswers.append(GrabAnswer(press: press, window: isLeftAlone ? nil : window?.id))
      if !areGrabAnswersHeld { answerGrab() }
    }
    return carryOut(decision) + (decision.isPassedOn ? deliver(event) : [])
  }

  mutating func answerGrab() {
    guard !grabAnswers.isEmpty else { return }
    let answer = grabAnswers.removeFirst()
    grab?.decisions.hear(window: answer.window, under: answer.press)
  }

  fileprivate mutating func carryOut(_ decision: WindowGrab.Decision) -> [(InputFeed, InputEvent)] {
    let playedBack = decision.playedBack.flatMap { deliver($0) }
    guard let feed = grab.flatMap({ inputReaders[$0.reader]?.feed }) else { return playedBack }
    return playedBack + decision.news.map { (feed, $0) }
  }

  /// Readers hear what apps are given.
  private mutating func deliver(_ event: InputEvent) -> [(InputFeed, InputEvent)] {
    heardByApps.append(event)
    switch event {
    case .pointerDown(let point, let keys):
      greenMenu.pressed(greenButton(at: point))
      press(at: point, holding: keys)
    case .pointerDragged(let point, let keys):
      greenMenu.pointerMoved(onto: greenButton(at: point))
      drag(to: point, holding: keys)
    case .pointerUp(let point, let keys):
      greenMenu.released(on: greenButton(at: point), holding: keys)
      release(at: point, holding: keys)
    case .dragCancelled, .windowGrabbed: break
    }
    return inputReaders.values.map { ($0.feed, event) }
  }

  mutating func moveHeld(_ window: WindowID, to origin: ScreenPoint) -> PlacementResult {
    takeOver(window)
    guard let frame = windows.first(where: { $0.id == window })?.frame else { return .gone }
    return take(Placement(window: window, frame: frame.with(x: origin.x, y: origin.y))) { $0 }
  }
}
