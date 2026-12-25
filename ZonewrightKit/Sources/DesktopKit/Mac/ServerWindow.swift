import AppKit
import ZoneModel

/// A window as the window server knows it. Reading it needs no access and never waits for its app.
struct ServerWindow: Sendable {
  let id: WindowID
  let owner: pid_t
  let frame: ScreenRect
  let isOnScreen: Bool

  /// Ordinary windows on screen, front to back. Zonewright's own windows are left out.
  static func onScreen() -> [ServerWindow] {
    let ownProcess = ProcessInfo.processInfo.processIdentifier
    return read([.optionOnScreenOnly, .excludeDesktopElements], relativeTo: kCGNullWindowID)
      .filter { $0.owner != ownProcess }
  }

  /// Ordinary windows on screen, front to back, Zonewright's own too.
  static func ordinaryOnScreen() -> [ServerWindow] {
    read([.optionOnScreenOnly, .excludeDesktopElements], relativeTo: kCGNullWindowID)
  }

  /// Nil when the window is closed, and also when it is off screen.
  static func find(_ id: WindowID) -> ServerWindow? {
    read(.optionIncludingWindow, relativeTo: id.rawValue).first
  }

  /// Nil only when the window is closed.
  static func anywhere(_ id: WindowID) -> ServerWindow? {
    describe([id])?.compactMap(ServerWindow.init).first
  }

  /// Every ordinary window of a process, on screen or not, and some that no person would call one.
  static func all(of owner: pid_t) -> [ServerWindow] {
    all().filter { $0.owner == owner }
  }

  static func all() -> [ServerWindow] {
    read([.optionAll, .excludeDesktopElements], relativeTo: kCGNullWindowID)
  }

  /// The processes with an ordinary window, on screen or not. Zonewright is left out.
  static func owners() -> Set<pid_t> {
    let windows = read([.optionAll, .excludeDesktopElements], relativeTo: kCGNullWindowID)
    return Set(windows.map(\.owner)).subtracting([ProcessInfo.processInfo.processIdentifier])
  }

  /// The window that a press at a point goes to, on any layer and of any app, Zonewright's too.
  @MainActor
  static func hit(at point: ScreenPoint) -> WindowID? {
    guard let point = NSPoint(point) else { return nil }
    let number = NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0)
    guard number > 0 else { return nil }
    return UInt32(exactly: number).map(WindowID.init(rawValue:))
  }

  /// The window that can be dragged by any part from here. Nil on anything but an ordinary window of
  /// another app, such as the desktop, a menu or a panel, and on those of the apps named.
  @MainActor
  static func grabbable(at point: ScreenPoint, except apps: Set<AppID> = []) -> WindowID? {
    guard let window = hit(at: point).flatMap(find),
      window.owner != ProcessInfo.processInfo.processIdentifier,
      apps.isEmpty || window.app.map(apps.contains) != true
    else { return nil }
    return window.id
  }

  /// Which of these windows still exist, on screen or not.
  static func open(among ids: Set<WindowID>) -> Set<WindowID> {
    guard let entries = describe(ids) else {
      // Not knowing must not count as closed.
      Log.desktop.error("Could not ask which windows are open.")
      return ids
    }
    let open = entries.compactMap { $0[kCGWindowNumber] as? UInt32 }
    return Set(open.map(WindowID.init(rawValue:)))
  }

  /// Where a window is, on screen or not, or nil once it is closed.
  static func frame(of id: WindowID) -> ScreenRect? {
    guard let bounds = describe([id])?.first?[kCGWindowBounds] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds)
    else { return nil }
    return try? ScreenRect(rect)
  }

  /// What the window server knows about these windows, or nil when it does not answer.
  private static func describe(_ ids: Set<WindowID>) -> [[CFString: Any]]? {
    // The list holds the window numbers themselves, not pointers to anything.
    var numbers = ids.map { UnsafeRawPointer(bitPattern: UInt($0.rawValue)) }
    guard let list = CFArrayCreate(nil, &numbers, numbers.count, nil) else { return nil }
    return CGWindowListCreateDescriptionFromArray(list) as? [[CFString: Any]]
  }

  /// Whether another window of the same app on screen has the same frame.
  var sharesFrame: Bool {
    Self.onScreen().contains { $0.owner == owner && $0.id != id && $0.frame.matches(frame) }
  }

  private static func read(
    _ options: CGWindowListOption, relativeTo window: CGWindowID
  ) -> [ServerWindow] {
    let list = CGWindowListCopyWindowInfo(options, window) as? [[CFString: Any]] ?? []
    return list.compactMap(ServerWindow.init)
  }

  private init?(_ entry: [CFString: Any]) {
    let ordinaryLayer = 0
    guard entry[kCGWindowLayer] as? Int == ordinaryLayer,
      entry[kCGWindowAlpha] as? Double != 0,
      let number = entry[kCGWindowNumber] as? UInt32,
      let owner = entry[kCGWindowOwnerPID] as? pid_t,
      let bounds = entry[kCGWindowBounds] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds),
      let frame = try? ScreenRect(rect)
    else { return nil }
    id = WindowID(rawValue: number)
    self.owner = owner
    self.frame = frame
    isOnScreen = entry[kCGWindowIsOnscreen] as? Bool ?? false
  }

  var app: AppID? { AppID(processIdentifier: owner) }
}

extension AppID {
  init?(processIdentifier: pid_t) {
    guard let app = NSRunningApplication(processIdentifier: processIdentifier),
      let identifier = app.bundleIdentifier
    else { return nil }
    self.init(rawValue: identifier)
  }
}

extension ScreenRect {
  /// For rectangles from the window server and the accessibility API, which already grow downward.
  init(_ rect: CGRect) throws {
    try self.init(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
  }
}
