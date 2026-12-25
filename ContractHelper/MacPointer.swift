import AppKit
import Carbon.HIToolbox
import DesktopContract
import DesktopKit
import ZoneModel

enum PointerError: Error {
  case notAllowed
  case noEvent
  case unsupportedKey
  case notOnAFixtureWindow
  case fixtureNotInFront
}

/// Moves the real pointer, but only while nobody uses the Mac and only to press fixture windows.
actor MacPointer: ContractPointer {
  private static let steps = 12
  private static let stepPause = Duration.milliseconds(10)
  /// Lets the window server and the fixture app catch up.
  private static let settlePause = Duration.milliseconds(150)

  private let fixture: pid_t
  private let source = CGEventSource(stateID: .privateState)
  private var watch: PersonWatch?
  private var heldKeys: ModifierKeys = []
  private var pressedPoint: ScreenPoint?

  init(fixture: pid_t) {
    self.fixture = fixture
  }

  func move(to point: ScreenPoint) async throws {
    try await prepare(for: point)
    try post(.mouseMoved, at: point)
    try await pause(for: Self.settlePause)
  }

  private func prepare(for point: ScreenPoint) async throws {
    guard CGPreflightPostEventAccess() else { throw PointerError.notAllowed }
    if watch == nil { watch = try PersonWatch() }
    try requireNobody()
    guard await isFixture(at: point) else { throw PointerError.notOnAFixtureWindow }
  }

  func press(at point: ScreenPoint, holding keys: ModifierKeys) async throws {
    try await prepare(for: point)
    try hold(keys)
    try post(.mouseMoved, at: point)
    try post(.leftMouseDown, at: point)
    pressedPoint = point
    try await pause(for: Self.settlePause)
  }

  func drag(to point: ScreenPoint, holding keys: ModifierKeys) async throws {
    guard let start = pressedPoint else { return }
    try requireNobody()
    try hold(keys)
    if point != start {
      for step in 1...Self.steps {
        let part = Double(step) / Double(Self.steps)
        let next = ScreenPoint(
          x: (start.x + (point.x - start.x) * part).rounded(),
          y: (start.y + (point.y - start.y) * part).rounded())
        try post(.leftMouseDragged, at: next)
        pressedPoint = next
        try await pause(for: Self.stepPause)
      }
    }
    try await pause(for: Self.settlePause)
  }

  func release(at point: ScreenPoint, holding keys: ModifierKeys) async throws {
    try requireNobody()
    try hold(keys)
    try post(.leftMouseUp, at: point)
    pressedPoint = nil
    try hold([])
    try await pause(for: Self.settlePause)
  }

  func holdKeys(_ keys: ModifierKeys) async throws {
    try requireNobody()
    try hold(keys)
    try await pause(for: Self.settlePause)
  }

  func pressEscape() async throws {
    try requireNobody()
    let front = await MainActor.run { NSWorkspace.shared.frontmostApplication?.processIdentifier }
    guard front == fixture else { throw PointerError.fixtureNotInFront }
    try postKey(kVK_Escape, isDown: true)
    try postKey(kVK_Escape, isDown: false)
    try await pause(for: Self.settlePause)
  }

  /// Leaves no button or key down, whatever went wrong.
  func letGo() {
    if let pressedPoint { try? post(.leftMouseUp, at: pressedPoint) }
    pressedPoint = nil
    try? hold([])
  }

  private func requireNobody() throws {
    do {
      try watch?.requireNobody()
    } catch {
      letGo()
      throw error
    }
  }

  /// Keeps looking for a person while it waits.
  private func pause(for duration: Duration) async throws {
    let end = ContinuousClock.now + duration
    repeat {
      try requireNobody()
      try await Task.sleep(for: min(Self.stepPause, duration))
    } while .now < end
    try requireNobody()
  }

  /// A window of this process there is the one over a green button, which hands presses on to it.
  private func isFixture(at point: ScreenPoint) async -> Bool {
    let window = await MainActor.run {
      NSPoint(point).map { NSWindow.windowNumber(at: $0, belowWindowWithWindowNumber: 0) }
    }
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
    let windows = list as? [[CFString: Any]] ?? []
    let owner = windows.first { $0[kCGWindowNumber] as? Int == window }?[kCGWindowOwnerPID]
    return [fixture, ProcessInfo.processInfo.processIdentifier].contains(owner as? pid_t)
  }

  // MARK: Events

  private static let supportedKeys: [(key: ModifierKeys, code: Int, flag: CGEventFlags)] = [
    (.shift, kVK_Shift, .maskShift), (.control, kVK_Control, .maskControl),
    (.option, kVK_Option, .maskAlternate),
  ]

  private var flags: CGEventFlags {
    Self.supportedKeys.reduce(into: []) { flags, supported in
      if heldKeys.contains(supported.key) { flags.insert(supported.flag) }
    }
  }

  private func hold(_ keys: ModifierKeys) throws {
    guard keys.isSubset(of: [.shift, .control, .option]) else { throw PointerError.unsupportedKey }
    for supported in Self.supportedKeys
    where keys.contains(supported.key) != heldKeys.contains(supported.key) {
      heldKeys.formSymmetricDifference(supported.key)
      try postKey(supported.code, isDown: keys.contains(supported.key))
    }
  }

  private func post(_ type: CGEventType, at point: ScreenPoint) throws {
    let location = CGPoint(x: point.x, y: point.y)
    try post(
      CGEvent(
        mouseEventSource: source, mouseType: type, mouseCursorPosition: location,
        mouseButton: .left))
  }

  private func postKey(_ key: Int, isDown: Bool) throws {
    try post(
      CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(key), keyDown: isDown))
  }

  private func post(_ event: CGEvent?) throws {
    guard let event else { throw PointerError.noEvent }
    event.flags = flags
    event.post(tap: .cgSessionEventTap)
  }
}
