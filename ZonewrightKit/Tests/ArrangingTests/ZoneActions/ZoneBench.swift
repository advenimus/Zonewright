import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// An arranger and windows on a simulated desktop.
///
/// The usable area of the main display is 1500 by 900 points at (0, 30), so the columns of the
/// built-in layout are 500 wide. The other display is to its right, 1500 by 900 at (1500, 0). The
/// first window is 800 by 600 at (100, 100) and has focus.
@MainActor
struct ZoneBench {
  let editor = AppID(rawValue: "com.example.editor")
  let window = WindowID(rawValue: 10)
  let free: ScreenRect
  let desktop: SimulatedDesktop
  let arranger: Arranger

  init(
    layout: Layout = .threeColumns, frame: [Double] = [100, 100, 800, 600],
    sizing: SimulatedWindow.Sizing = .any, quirk: SimulatedWindow.Quirk? = nil,
    settlingTime: Duration = .zero
  ) throws {
    free = try ScreenRect(frame)
    desktop = SimulatedDesktop(
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), bounds: try ScreenRect([0, 0, 1500, 1000]),
          usableArea: try ScreenRect([0, 30, 1500, 900]), currentSpace: nil),
        Display(
          id: DisplayID(rawValue: "right"), bounds: try ScreenRect([1500, 0, 1500, 900]),
          usableArea: try ScreenRect([1500, 0, 1500, 900]), currentSpace: nil),
      ],
      windows: [
        SimulatedWindow(id: window, app: editor, frame: free, sizing: sizing, quirk: quirk)
      ],
      focusedWindow: window, settlingTime: settlingTime)
    arranger = Arranger(desktop: desktop, layout: layout)
  }

  /// Opens another window in front without giving it focus, and returns its number.
  @discardableResult
  func open(
    _ number: UInt32, at frame: [Double], app: String = "com.example.other",
    sizing: SimulatedWindow.Sizing = .any, quirk: SimulatedWindow.Quirk? = nil
  ) throws -> WindowID {
    let id = WindowID(rawValue: number)
    desktop.open([
      SimulatedWindow(
        id: id, app: AppID(rawValue: app), frame: try ScreenRect(frame), sizing: sizing,
        quirk: quirk)
    ])
    return id
  }

  func perform(_ command: Command) async -> Outcome {
    await arranger.perform(command)
  }

  /// Does what sets a test up, and has to work.
  func setUp(_ commands: Command...) async {
    for command in commands { #expect(await perform(command) == .done) }
  }

  func waitUntil(_ condition: () async -> Bool) async throws {
    for _ in 0..<2000 {
      if await condition() { return }
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await condition())
  }

  func frame(of window: WindowID? = nil) async -> ScreenRect? {
    await desktop.frame(of: window ?? self.window)
  }
}

extension Layout {
  /// Columns of equal width.
  static func columns(_ count: Int) throws -> Layout {
    let width = 1 / Double(count)
    return try Layout(
      name: "Columns",
      zones: (0..<count).map { index in
        Zone(bounds: try FractionalRect(x: Double(index) * width, y: 0, width: width, height: 1))
      })
  }

  /// Two rows of two, numbered in reading order.
  static func grid() throws -> Layout {
    try Layout(
      name: "Grid",
      zones: [(0, 0), (0.5, 0), (0, 0.5), (0.5, 0.5)].map { x, y in
        Zone(bounds: try FractionalRect(x: x, y: y, width: 0.5, height: 0.5))
      })
  }
}

extension ScreenRect {
  init(_ values: [Double]) throws {
    try self.init(x: values[0], y: values[1], width: values[2], height: values[3])
  }
}
