import DesktopKit
import Foundation
import ZoneModel

struct SimulatedInputReader {
  let feed: InputFeed
  var hearsEscape = false
}

/// What a person does with the pointer. It needs no access, and moves windows as macOS does.
extension SimulatedDesktop {
  /// Presses the button, which also brings the window there to the front.
  public func press(at point: ScreenPoint, holding keys: ModifierKeys = []) {
    state.withLock { $0.lastPress = .now }
    send(.pointerDown(at: point, holding: keys))
  }

  /// The same point again changes only the held keys.
  public func drag(to point: ScreenPoint, holding keys: ModifierKeys = []) {
    send(.pointerDragged(to: point, holding: keys))
  }

  public func release(at point: ScreenPoint, holding keys: ModifierKeys = []) {
    send(.pointerUp(at: point, holding: keys))
  }

  /// Presses the button on one of Zonewright's own windows, which readers of `input` do not hear.
  public func pressOwnWindow() {
    state.withLock { $0.isButtonDown = true }
  }

  /// Lets go of the button without anyone hearing of it, as when the screen has locked.
  public func loseRelease() {
    state.withLock { state in
      state.isButtonDown = false
      state.press = nil
    }
  }

  /// Moves the pointer with no button down.
  public func movePointer(to point: ScreenPoint) {
    let readers = state.withLock { state in
      state.pointer = point
      state.greenMenu.pointerMoved(onto: state.greenButton(at: point))
      return Array(state.pointerReaders.values)
    }
    for reader in readers { reader.yield(point) }
  }

  /// Moves the pointer onto one of Zonewright's own windows, which readers of `pointerMoves` do not
  /// hear.
  public func movePointerOntoOwnWindow(at point: ScreenPoint) {
    state.withLock { $0.pointer = point }
  }

  /// Where the pointer is can no longer be told.
  public func losePointer() {
    state.withLock { $0.pointer = nil }
  }

  public func pointerLocation() async -> ScreenPoint? {
    state.withLock(\.pointer)
  }

  /// How many readers of `pointerMoves` there are.
  public var pointerReaders: Int {
    state.withLock(\.pointerReaders.count)
  }

  public var pointerMoves: AsyncStream<ScreenPoint> {
    AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
      let reader = UUID()
      state.withLock { $0.pointerReaders[reader] = continuation }
      continuation.onTermination = { [weak self] _ in
        self?.state.withLock { $0.pointerReaders[reader] = nil }
      }
    }
  }

  public func pressEscape() {
    let feeds = state.withLock { $0.inputReaders.values.filter(\.hearsEscape).map(\.feed) }
    for feed in feeds { feed.send(.dragCancelled) }
  }

  /// How many readers of `input` are handed the keys a person types right now, to hear Escape.
  public var escapeListeners: Int {
    state.withLock { $0.inputReaders.values.count(where: \.hearsEscape) }
  }

  /// How many readers of `input` there are.
  public var inputReaders: Int {
    state.withLock(\.inputReaders.count)
  }

  /// How often the frame of a single window was asked for.
  public var frameReads: Int {
    state.withLock(\.frameReads)
  }

  /// How often it was asked whether a point is in a title area, which on a Mac waits for an app.
  public var titleAreaQuestions: Int {
    state.withLock(\.titleAreaQuestions)
  }

  /// Whether every reader has dealt with all input so far.
  public var isInputHandled: Bool {
    state.withLock { $0.inputReaders.values.allSatisfy(\.feed.isIdle) }
  }

  public var input: InputEvents {
    let reader = UUID()
    let (events, feed) = InputEvents.make(
      onEnd: { [weak self] in
        self?.state.withLock { state in
          state.inputReaders[reader] = nil
          if state.grab?.reader == reader { state.grab = nil }
        }
      },
      onListenForEscape: { [weak self] isOn in
        self?.state.withLock { state in
          state.inputReaders[reader]?.hearsEscape = isOn && state.isButtonDown
        }
      },
      onGrabWindows: { [weak self] keys, apps in
        self?.grabWindows(with: keys, except: apps, for: reader)
      })
    state.withLock { $0.inputReaders[reader] = SimulatedInputReader(feed: feed) }
    return events
  }

  private func send(_ event: InputEvent) {
    switch event {
    case .pointerDown(let point, let keys), .pointerDragged(let point, let keys),
      .pointerUp(let point, let keys):
      state.withLock { $0.pointer = point }
      holdKeys(keys)
    case .dragCancelled, .windowGrabbed: break
    }
    let heard = state.withLock { state in
      switch event {
      case .pointerDown: state.isButtonDown = true
      case .pointerUp: state.letGoOfButton()
      case .pointerDragged, .dragCancelled, .windowGrabbed: break
      }
      return state.handle(event)
    }
    for (feed, event) in heard { feed.send(event) }
  }

  public func frame(of window: WindowID) async -> ScreenRect? {
    let (frame, action) = state.withLock { state in
      defer { state.afterNextFrameRead = nil }
      return (state.readFrame(of: window), state.afterNextFrameRead)
    }
    await action?()
    return frame
  }

  /// Runs something once, just after a window's frame has been read and before the reader gets it.
  public func afterNextFrameRead(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.afterNextFrameRead = action }
  }

  public func windowHit(at point: ScreenPoint) async -> WindowID? {
    state.withLock { $0.window(at: point)?.id }
  }

  public func greenButton(at point: ScreenPoint) async -> GreenButton? {
    let action = state.withLock { state in
      defer { state.beforeNextGreenButtonAnswer = nil }
      state.greenButtonQuestions += 1
      return state.beforeNextGreenButtonAnswer
    }
    await action?()
    return state.withLock { state in
      guard let button = state.greenButton(at: point), button != state.greenMenu.heldBack,
        !state.greenMenu.isShown,
        let window = state.windows.first(where: { $0.id == button.window }), !window.isFullScreen,
        window.quirk != .refuses, state.access.covers(window.app)
      else { return nil }
      return button
    }
  }

  /// How often it was asked for a green button, which on a Mac waits for an app.
  public var greenButtonQuestions: Int {
    state.withLock(\.greenButtonQuestions)
  }

  /// Runs something once, while the app is taking its time to answer about its green button.
  public func beforeNextGreenButtonAnswer(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.beforeNextGreenButtonAnswer = action }
  }

  public func isTitleArea(_ point: ScreenPoint, of window: WindowID) async -> Bool {
    let action = state.withLock { state in
      defer { state.beforeNextTitleAreaAnswer = nil }
      state.titleAreaQuestions += 1
      return state.beforeNextTitleAreaAnswer
    }
    await action?()
    return state.withLock { state in
      guard let hit = state.window(at: point), hit.id == window else { return false }
      return state.access.covers(hit.app) && hit.saysTitleArea(at: point)
    }
  }

  /// Runs something once, while the app is taking its time to answer about its title area.
  public func beforeNextTitleAreaAnswer(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.beforeNextTitleAreaAnswer = action }
  }
}

extension SimulatedDesktop.State {
  /// The window that a press at a point goes to.
  func window(at point: ScreenPoint) -> SimulatedWindow? {
    windows.first {
      $0.isOnScreen && $0.kind != .clickThroughPanel && $0.frame.contains(point)
    }
  }

  mutating func press(at point: ScreenPoint, holding keys: ModifierKeys) {
    guard let window = window(at: point) else { return }
    if window.kind == .ordinary { bringForward(window.id) } else { raise(window.id) }
    let grip = window.grip(at: point)
    // With only Control held macOS does not take hold of a title bar.
    let isHeldOff = grip == .title && keys == .control
    press = SimulatedPress(
      window: window.id, start: point, startFrame: window.frame, grip: isHeldOff ? .content : grip)
  }

  mutating func drag(to point: ScreenPoint, holding keys: ModifierKeys) {
    press?.pointer = point
    press?.keepsProportions = keys.contains(.shift)
    guard let press, let frame = press.frame,
      let index = windows.firstIndex(where: { $0.id == press.window }),
      windows[index].quirk != .reportsNoMotion
    else { return }
    windows[index].frame = windows[index].dragged(to: frame, with: press.grip)
  }

  mutating func letGoOfButton() {
    isButtonDown = false
    for reader in inputReaders.keys { inputReaders[reader]?.hearsEscape = false }
  }

  mutating func release(at point: ScreenPoint, holding keys: ModifierKeys) {
    drag(to: point, holding: keys)
    guard let press, let index = windows.firstIndex(where: { $0.id == press.window }) else {
      return
    }
    // A click leaves whatever the window was still doing alone.
    if press.pointer != press.start, let dropped = press.frame { windows[index].letGo(at: dropped) }
    self.press = nil
  }

  mutating func readFrame(of window: WindowID) -> ScreenRect? {
    frameReads += 1
    if let reads = landings[window]?.readsLeft {
      landings[window]?.readsLeft = reads - 1
      if reads <= 1 { land(window) }
    }
    guard let index = windows.firstIndex(where: { $0.id == window }) else { return nil }
    return windows[index].readFrame()
  }
}
