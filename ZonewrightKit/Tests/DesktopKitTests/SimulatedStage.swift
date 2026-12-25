import DesktopContract
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// Fixture windows on a simulated desktop.
struct SimulatedStage: ContractStage {
  let fixtureApp = AppID(rawValue: "com.example.fixture")
  let simulation: SimulatedDesktop
  private static let ids: [FixtureWindow: WindowID] = [
    .normal: WindowID(rawValue: 1), .minimumSize: WindowID(rawValue: 2),
    .fixedSize: WindowID(rawValue: 3), .movesLate: WindowID(rawValue: 4),
    .correctsSizeLate: WindowID(rawValue: 5),
  ]

  var desktop: any Desktop { simulation }
  var pointer: any ContractPointer { SimulatedPointer(desktop: simulation) }

  init(access: SimulatedAccess) throws {
    simulation = SimulatedDesktop(
      access: access,
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), name: "Main display",
          bounds: try ScreenRect(x: 0, y: 0, width: 1728, height: 1030),
          usableArea: try ScreenRect(x: 0, y: 30, width: 1728, height: 1000),
          currentSpace: SpaceID(rawValue: "first"),
          spaces: [Space(id: SpaceID(rawValue: "first")), Space(id: SpaceID(rawValue: "second"))])
      ],
      windows: [], focusedWindow: nil, settlingTime: .milliseconds(20))
  }

  func openWindows() async throws -> [FixtureWindow: WindowID] {
    let minimum = SimulatedWindow.Sizing.atLeast(
      width: FixtureSize.minimum.width, height: FixtureSize.minimum.height)
    simulation.open([
      try window(.normal, size: FixtureSize.start, sizing: .any),
      try window(.minimumSize, size: FixtureSize.minimum, sizing: minimum),
      try window(.fixedSize, size: FixtureSize.fixed, sizing: .fixed),
      try window(.movesLate, size: FixtureSize.start, sizing: .any, quirk: .movesLate),
      try window(.correctsSizeLate, size: FixtureSize.minimum, sizing: minimum),
    ])
    return Self.ids

    func window(
      _ kind: FixtureWindow, size: (width: Double, height: Double), sizing: SimulatedWindow.Sizing,
      quirk: SimulatedWindow.Quirk? = nil
    ) throws -> SimulatedWindow {
      SimulatedWindow(
        id: try id(kind), app: fixtureApp,
        frame: try ScreenRect(x: 100, y: 100, width: size.width, height: size.height),
        sizing: sizing, quirk: quirk)
    }
  }

  func open(_ window: ExtraWindow) async throws -> WindowID {
    let id = simulation.nextWindow
    let role: SimulatedWindow.Role =
      switch window {
      case .standard: .standard
      case .dialog, .sheet: .dialog
      case .tab: .tab
      }
    simulation.open([
      SimulatedWindow(
        id: id, app: fixtureApp, frame: try ScreenRect(x: 200, y: 200, width: 480, height: 320),
        role: role)
    ])
    return id
  }

  func close(_ window: FixtureWindow) async throws {
    simulation.close(try id(window))
  }

  func hide(_ window: FixtureWindow) async throws {
    simulation.hide(try id(window))
  }

  func minimize(_ window: FixtureWindow) async throws {
    simulation.hide(try id(window))
  }

  func hideApp() async throws {
    for window in Self.ids.values { simulation.hide(window) }
  }

  private func id(_ window: FixtureWindow) throws -> WindowID {
    try #require(Self.ids[window])
  }

  func raise(_ window: FixtureWindow) async throws {
    simulation.raise(try id(window))
  }

  func cover(_ window: FixtureWindow, with panel: FixturePanel) async throws -> WindowID {
    let cover = WindowID(rawValue: 6)
    simulation.open([
      SimulatedWindow(
        id: cover, app: fixtureApp, frame: try #require(await simulation.frame(of: id(window))),
        kind: panel == .solid ? .panel : .clickThroughPanel)
    ])
    return cover
  }

  func dimmed(among windows: Set<WindowID>) async throws -> Set<WindowID> {
    simulation.dimmedWindows.intersection(windows)
  }

  func isGreenButtonMenuShown() async throws -> Bool { simulation.isGreenButtonMenuShown }

  func greenButtonClicks() async throws -> [ModifierKeys] {
    simulation.greenButtonClicks(on: try id(.normal))
  }

  func activate() async throws {
    simulation.click(try id(.normal))
  }

  func bringOwnAppForward() async throws {
    simulation.activateOwnApp()
  }

  func turnOnTiling() async throws {
    simulation.setTiling(Set(TilingSwitch.allCases))
  }

  func stopResponding() async throws {
    simulation.stopResponding(fixtureApp)
  }
}

struct SimulatedPointer: ContractPointer {
  let desktop: SimulatedDesktop

  func move(to point: ScreenPoint) async {
    desktop.movePointer(to: point)
  }

  func press(at point: ScreenPoint, holding keys: ModifierKeys) async {
    desktop.press(at: point, holding: keys)
  }

  func drag(to point: ScreenPoint, holding keys: ModifierKeys) async throws {
    desktop.drag(to: point, holding: keys)
    // Moves that wait together become one, so a reader must catch up to hear each.
    while !desktop.isInputHandled { try await Task.sleep(for: .milliseconds(1)) }
  }

  func release(at point: ScreenPoint, holding keys: ModifierKeys) async {
    desktop.release(at: point, holding: keys)
  }

  func holdKeys(_ keys: ModifierKeys) async {
    desktop.holdKeys(keys)
  }

  func pressEscape() async {
    desktop.pressEscape()
  }
}
