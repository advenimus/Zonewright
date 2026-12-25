import AppKit
import DesktopContract
import DesktopKit
import ZoneModel

/// The fixture app's windows on the real desktop.
struct MacStage: ContractStage {
  private static let longestWait = Duration.seconds(5)

  let desktop: any Desktop
  let fixtureApp: AppID
  var pointer: any ContractPointer { realPointer }
  private let realPointer: MacPointer
  private let fixture: FixtureProcess

  init(desktop: any Desktop) throws {
    self.desktop = desktop
    fixture = try FixtureProcess()
    fixtureApp = fixture.app
    realPointer = MacPointer(fixture: fixture.identifier)
  }

  private init(desktop: any Desktop, sharing stage: MacStage) {
    self.desktop = desktop
    fixture = stage.fixture
    fixtureApp = stage.fixtureApp
    realPointer = stage.realPointer
  }

  /// The same fixture windows, seen through another desktop.
  func with(_ desktop: any Desktop) -> MacStage {
    MacStage(desktop: desktop, sharing: self)
  }

  func letGoOfPointer() async {
    await realPointer.letGo()
  }

  func quit() {
    MacDesktop.forgetContractTiling()
    fixture.quit()
  }

  /// Whether the fixture windows may be controlled. With access to chosen apps, only trying tells.
  func access() async throws -> ContractCheck.RequiredAccess {
    let windows = try await openWindows()
    let snapshot = await desktop.snapshot()
    switch snapshot.access {
    case .none: return .denied
    case .allApps: return .granted
    case .chosenApps:
      guard let window = snapshot.windows.first(where: { $0.id == windows[.normal] }) else {
        throw FixtureError.windowsNotShown
      }
      let results = await desktop.place([Placement(window: window.id, frame: window.frame)])
      return results == [.needsAccess(fixtureApp)] ? .denied : .granted
    }
  }

  func openWindows() async throws -> [FixtureWindow: WindowID] {
    let answer = try await fixture.send("open")
    let numbers = try JSONDecoder().decode([String: UInt32].self, from: Data(answer.utf8))
    var windows: [FixtureWindow: WindowID] = [:]
    for (name, number) in numbers {
      guard let window = FixtureWindow(rawValue: name) else { throw FixtureError.answer(answer) }
      windows[window] = WindowID(rawValue: number)
    }
    let opened = Set(windows.values)
    try await wait(or: .windowsNotShown) {
      await opened.isSubset(of: desktop.snapshot().windows.map(\.id))
    }
    return windows
  }

  func open(_ window: ExtraWindow) async throws -> WindowID {
    let answer = try await fixture.send("extra \(window.rawValue)")
    guard let number = UInt32(answer) else { throw FixtureError.answer(answer) }
    let id = WindowID(rawValue: number)
    try await wait(or: .windowsNotShown) {
      await desktop.snapshot().windows.contains { $0.id == id }
    }
    return id
  }

  func greenButtonClicks() async throws -> [ModifierKeys] {
    let answer = try await fixture.send("greenbutton")
    let clicks = try JSONDecoder().decode([ModifierKeys.RawValue].self, from: Data(answer.utf8))
    return clicks.map(ModifierKeys.init)
  }

  /// The menu is drawn for the app by a process of macOS.
  func isGreenButtonMenuShown() async throws -> Bool {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
    return (list as? [[CFString: Any]] ?? []).contains {
      ($0[kCGWindowLayer] as? Int ?? 0) >= NSWindow.Level.popUpMenu.rawValue
        && $0[kCGWindowOwnerName] as? String == "ThemeWidgetControlViewService"
    }
  }

  /// The dimming is the only window of this process at the level of ordinary windows.
  func dimmed(among windows: Set<WindowID>) async throws -> Set<WindowID> {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
    let ordinary = (list as? [[CFString: Any]] ?? []).filter { $0[kCGWindowLayer] as? Int == 0 }
    let own = ProcessInfo.processInfo.processIdentifier
    guard let dimming = ordinary.firstIndex(where: { $0[kCGWindowOwnerPID] as? pid_t == own })
    else { return [] }
    let behind = ordinary[dimming...].compactMap { $0[kCGWindowNumber] as? UInt32 }
    return windows.intersection(behind.map(WindowID.init(rawValue:)))
  }

  /// macOS refuses an app in the background that activates itself, but opens a running app in front.
  func activate() async throws {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = true
    _ = try await NSWorkspace.shared.openApplication(at: fixture.url, configuration: configuration)
    try await wait(or: .notInFront) {
      let front = await MainActor.run { NSWorkspace.shared.frontmostApplication }
      return front?.processIdentifier == fixture.identifier
    }
  }

  /// As `activate`, but of the helper itself, which here is the app whose desktop is checked.
  func bringOwnAppForward() async throws {
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = true
    _ = try await NSWorkspace.shared.openApplication(
      at: Bundle.main.bundleURL, configuration: configuration)
    try await wait(or: .notInFront) {
      let front = await MainActor.run { NSWorkspace.shared.frontmostApplication }
      return front?.processIdentifier == ProcessInfo.processInfo.processIdentifier
    }
  }

  func raise(_ window: FixtureWindow) async throws {
    let answer = try await fixture.send("raise \(window.rawValue)")
    guard let number = UInt32(answer) else { throw FixtureError.answer(answer) }
    try await wait(or: .notInFront) {
      let front = await desktop.snapshot().windows.first { $0.app == fixtureApp }
      return front?.id == WindowID(rawValue: number)
    }
  }

  func cover(_ window: FixtureWindow, with panel: FixturePanel) async throws -> WindowID {
    let answer = try await fixture.send("cover \(window.rawValue) \(panel.rawValue)")
    guard let number = UInt32(answer) else { throw FixtureError.answer(answer) }
    // The desktop does not list panels, so this asks macOS itself.
    try await wait(or: .windowsNotShown) {
      let shown = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
      let windows = shown as? [[CFString: Any]] ?? []
      return windows.contains { $0[kCGWindowNumber] as? UInt32 == number }
    }
    return WindowID(rawValue: number)
  }

  func close(_ window: FixtureWindow) async throws {
    try await fixture.expectOK("close \(window.rawValue)")
  }

  func hide(_ window: FixtureWindow) async throws {
    try await takeOffScreen("hide \(window.rawValue)")
  }

  func minimize(_ window: FixtureWindow) async throws {
    try await takeOffScreen("minimize \(window.rawValue)")
  }

  func hideApp() async throws {
    try await takeOffScreen("hideapp")
  }

  /// The fixture app answers with the number of a window that goes.
  private func takeOffScreen(_ command: String) async throws {
    let answer = try await fixture.send(command)
    guard let number = UInt32(answer) else { throw FixtureError.answer(answer) }
    try await wait(or: .stillShown) {
      await !desktop.snapshot().windows.contains { $0.id == WindowID(rawValue: number) }
    }
  }

  func turnOnTiling() async throws {
    MacDesktop.forgetContractTiling()
  }

  func stopResponding() async throws {
    try await fixture.expectOK("hang")
  }

  private func wait(or failure: FixtureError, until condition: () async -> Bool) async throws {
    let began = ContinuousClock.now
    while .now - began < Self.longestWait {
      if await condition() { return }
      try await Task.sleep(for: .milliseconds(50))
    }
    throw failure
  }
}
