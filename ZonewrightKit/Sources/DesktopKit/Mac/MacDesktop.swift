import AppKit
import ZoneModel

/// The desktop of the Mac the app runs on.
///
/// Calls to other apps wait for those apps, so each runs on that app's own queue, never on the main
/// thread. The window list and the displays come from macOS itself and do not wait.
public final class MacDesktop: Desktop {
  private static let longestWaitForApp: Float = 1
  private static let longestWaitForFocus = Duration.milliseconds(500)
  private static let longestWaitForClosing = Duration.milliseconds(200)
  private static let checkPause = 0.02
  private static let accessCheckInterval = Duration.seconds(1)

  let queues = AppQueues()
  let latest = LatestPlacements()
  let enhancedInterface = EnhancedInterface()
  private let identifier: WindowIdentifier
  private let tiling: MacTiling
  private let dimmer = MacDimmer()
  private let greenButtonCover = GreenButtonCover()

  /// `tilingDomain` is the preferences file with the switches for window tiling. Nil is that of macOS.
  public init(matching: WindowMatching = .byIdentifier, tilingDomain: String? = nil) {
    identifier = WindowIdentifier(matching)
    tiling = MacTiling(domain: tilingDomain ?? MacTiling.domain)
    AccessibilityElement.limitWaiting(to: Self.longestWaitForApp)
  }

  public var events: AsyncStream<DesktopEvent> { MacEvents.stream() }

  public var input: InputEvents { MacInput.events() }

  public var pointerMoves: AsyncStream<ScreenPoint> { MacPointerMoves.stream() }

  public var modifierKeyChanges: AsyncStream<HeldKeys> { MacHand.modifierKeyChanges() }

  public func holdBackMenu(of button: GreenButton?) {
    greenButtonCover.cover(button)
  }

  public func handState() async -> HandState? { MacHand.state() }

  public func dim(_ dimming: Dimming?) async -> Bool {
    await dimmer.dim(dimming)
  }

  public func open(_ app: AppID) async throws {
    let workspace = NSWorkspace.shared
    guard let url = workspace.urlForApplication(withBundleIdentifier: app.rawValue) else {
      throw DesktopError.appNotFound(app)
    }
    _ = try await workspace.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
  }

  public func tilingSwitchesOn() async -> Set<TilingSwitch> { tiling.switchesOn() }

  public func turnOffTiling(_ switches: Set<TilingSwitch>) async { tiling.turnOff(switches) }

  // MARK: Reading

  public func access() async -> Access { MacAccess.level }

  public func openWindows(among windows: Set<WindowID>) async -> Set<WindowID> {
    ServerWindow.open(among: windows)
  }

  public func frame(of window: WindowID) async -> ScreenRect? {
    ServerWindow.frame(of: window)
  }

  public func windowHit(at point: ScreenPoint) async -> WindowID? {
    await ServerWindow.hit(at: point)
  }

  public func pointerLocation() async -> ScreenPoint? {
    CGEvent(source: nil).map { ScreenPoint(x: $0.location.x, y: $0.location.y) }
  }

  public func isTitleArea(_ point: ScreenPoint, of window: WindowID) async -> Bool {
    guard let window = ServerWindow.find(window), TitleArea.mayContain(point, in: window.frame),
      MacAccess.covers(window.app), await ServerWindow.hit(at: point) == window.id
    else { return false }
    return await queues.run(for: window.owner) { [self] in
      do throws(AccessibilityFailure) {
        guard let element = try element(for: window) else { return false }
        let app = AccessibilityElement(app: window.owner)
        return try TitleArea(app: app, window: element).contains(point)
      } catch {
        Log.desktop.info(
          "Could not tell a title area: \(String(describing: error), privacy: .public)")
        return false
      }
    }
  }

  public func waitForAccess(toAppOf window: WindowID) async -> Bool {
    guard let window = ServerWindow.find(window) else { return false }
    let app = window.app
    while !Task.isCancelled, NSRunningApplication(processIdentifier: window.owner) != nil {
      if MacAccess.covers(app) { return true }
      try? await Task.sleep(for: Self.accessCheckInterval)
    }
    return false
  }

  public func snapshot() async -> DesktopSnapshot {
    let displays = await MainActor.run { MacDisplays.current() }
    return DesktopSnapshot(
      access: MacAccess.level,
      displays: displays,
      windows: ServerWindow.onScreen().map { Window(id: $0.id, app: $0.app, frame: $0.frame) })
  }

  public func focusedWindow() async -> WindowID? {
    let frontmost = await MainActor.run { NSWorkspace.shared.frontmostApplication }
    guard let app = frontmost?.processIdentifier else { return nil }
    let candidates = ServerWindow.onScreen().filter { $0.owner == app }
    guard let front = candidates.first else { return nil }
    guard MacAccess.covers(front.app) else { return front.id }
    return await queues.run(for: app) { [self] in
      do throws(AccessibilityFailure) {
        let window = try AccessibilityElement(app: app).focusedWindow()
        return try windowID(of: window, among: candidates)
      } catch {
        switch error {
        case .notAllowed, .notResponding: return front.id
        case .gone, .unsupported, .ambiguous: return nil
        }
      }
    }
  }

  public func frontWindow() async -> WindowID? {
    let frontmost = await MainActor.run { NSWorkspace.shared.frontmostApplication }
    guard let app = frontmost?.processIdentifier else { return nil }
    return ServerWindow.onScreen().first { $0.owner == app }?.id
  }

  func windowID(
    of element: AccessibilityElement, among candidates: [ServerWindow]
  ) throws(AccessibilityFailure) -> WindowID? {
    if let id = latest.window(of: element) { return id }
    return try identifier.id(of: element, among: candidates)
  }

  /// Zonewright's own windows are left out of the lists that other apps' windows come from, so when
  /// it is in front the answer is its key window.
  public func windowInUse() async -> WindowID? {
    let own: WindowID?? = await MainActor.run {
      let ownProcess = ProcessInfo.processInfo.processIdentifier
      guard NSWorkspace.shared.frontmostApplication?.processIdentifier == ownProcess else {
        return nil
      }
      let window = NSApplication.shared.keyWindow.flatMap { $0.level == .normal ? $0 : nil }
      return .some(window.map { WindowID(rawValue: UInt32(clamping: $0.windowNumber)) })
    }
    if let own { return own }
    return await focusedWindow()
  }

  /// A window on its way was found already, and its frame may not tell it from others now.
  func element(for window: ServerWindow) throws(AccessibilityFailure) -> AccessibilityElement? {
    if let element = latest.element(of: window.id) { return element }
    return try identifier.element(for: window)
  }

  /// The window server still lists a window for a moment after its app has closed it.
  static func isClosing(_ window: ServerWindow) -> Bool {
    let began = ContinuousClock.now
    while let current = ServerWindow.find(window.id), current.isOnScreen {
      guard .now - began < longestWaitForClosing else { return false }
      Thread.sleep(forTimeInterval: checkPause)
    }
    return true
  }

  // MARK: Focus

  public func focus(_ window: WindowID) async -> FocusResult {
    guard let window = ServerWindow.find(window) else { return .gone }
    let app = window.app
    guard MacAccess.covers(app) else { return .needsAccess(app) }
    do throws(AccessibilityFailure) {
      let element = try await askForFocus(window)
      guard try await waitForFocus(of: element, in: window.owner) else { return .refused }
      return await waitUntilInFront(window) ? .focused : .refused
    } catch {
      Log.desktop.notice(
        "A window did not take focus: \(String(describing: error), privacy: .public)")
      return switch error {
      case .notAllowed: .needsAccess(app)
      case .gone: .gone
      case .notResponding, .unsupported, .ambiguous: .refused
      }
    }
  }

  private func askForFocus(
    _ window: ServerWindow
  ) async throws(AccessibilityFailure) -> AccessibilityElement {
    try await onQueue(of: window.owner) {
      [self] () throws(AccessibilityFailure) -> AccessibilityElement in
      guard let element = try element(for: window) else {
        throw Self.isClosing(window) ? .gone : .unsupported
      }
      try element.set(kAXMainAttribute, to: kCFBooleanTrue)
      try element.perform(kAXRaiseAction)
      try AccessibilityElement(app: window.owner).set(kAXFrontmostAttribute, to: kCFBooleanTrue)
      return element
    }
  }

  /// Leaves the app's queue free between looks, as the person may be dragging the window meanwhile.
  private func waitForFocus(
    of window: AccessibilityElement, in owner: pid_t
  ) async throws(AccessibilityFailure) -> Bool {
    let began = ContinuousClock.now
    while .now - began < Self.longestWaitForFocus, !Task.isCancelled {
      let hasFocus = try await onQueue(of: owner) { () throws(AccessibilityFailure) -> Bool in
        let app = AccessibilityElement(app: owner)
        guard try app.flag(kAXFrontmostAttribute) else { return false }
        return CFEqual(try app.focusedWindow().element, window.element)
      }
      if hasFocus { return true }
      try? await Task.sleep(for: .seconds(Self.checkPause))
    }
    return false
  }

  private func onQueue<Value: Sendable>(
    of app: pid_t, _ work: @escaping @Sendable () throws(AccessibilityFailure) -> Value
  ) async throws(AccessibilityFailure) -> Value {
    let result = await queues.run(for: app) { () -> Result<Value, AccessibilityFailure> in
      do throws(AccessibilityFailure) {
        return .success(try work())
      } catch {
        return .failure(error)
      }
    }
    return try result.get()
  }

  /// The app knows it has focus a little before macOS reports it in front and the window server moves
  /// its window up. Without waiting, a snapshot taken next would show the old order.
  private func waitUntilInFront(_ window: ServerWindow) async -> Bool {
    let began = ContinuousClock.now
    var isFrontmost = false
    while .now - began < Self.longestWaitForFocus, !Task.isCancelled {
      let frontmost = await MainActor.run { NSWorkspace.shared.frontmostApplication }
      isFrontmost = frontmost?.processIdentifier == window.owner
      if isFrontmost, ServerWindow.onScreen().first?.id == window.id { return true }
      try? await Task.sleep(for: .seconds(Self.checkPause))
    }
    // It has focus even if another app keeps a window above it.
    return isFrontmost
  }
}
