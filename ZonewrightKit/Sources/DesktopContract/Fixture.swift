import DesktopKit
import ZoneModel

/// What a check gets to work with: freshly opened windows on a desktop.
struct Fixture: Sendable {
  private static let longestWaitForInput = Duration.seconds(2)
  private static let longestWaitForWindow = Duration.seconds(1)

  let stage: any ContractStage
  let windows: [FixtureWindow: WindowID]

  var desktop: any Desktop { stage.desktop }

  func id(_ window: FixtureWindow) throws -> WindowID {
    guard let id = windows[window] else {
      throw ContractFailure(description: "The fixture app did not open its \(window) window.")
    }
    return id
  }

  /// Where macOS shows the window, or nil when it is not on screen.
  func frame(of window: FixtureWindow) async throws -> ScreenRect? {
    let id = try id(window)
    return await desktop.snapshot().windows.first { $0.id == id }?.frame
  }

  func requireFrame(of window: FixtureWindow) async throws -> ScreenRect {
    guard let frame = try await frame(of: window) else {
      throw ContractFailure(description: "The \(window) window is not on screen.")
    }
    return frame
  }

  /// What the desktop hears, up to the release, while something is done with the pointer.
  func input(
    during action: (any ContractPointer) async throws -> Void
  ) async throws -> [InputEvent] {
    try await input { pointer, _ in try await action(pointer) }
  }

  func input(
    during action: (any ContractPointer, InputEvents) async throws -> Void
  ) async throws -> [InputEvent] {
    let events = await desktop.input
    let listening = Task {
      var heard: [InputEvent] = []
      for await event in events {
        heard.append(event)
        if case .pointerUp = event { break }
      }
      return heard
    }
    defer { listening.cancel() }
    try await action(stage.pointer, events)
    let timeout = Task {
      try await Task.sleep(for: Self.longestWaitForInput)
      listening.cancel()
    }
    defer { timeout.cancel() }
    return await listening.value
  }

  /// The usable area of the display the fixture windows are on.
  func usableArea() async throws -> ScreenRect {
    let snapshot = await desktop.snapshot()
    guard let frame = try await frame(of: .normal),
      let display = snapshot.displays.display(holding: frame)
    else {
      throw ContractFailure(description: "The fixture windows are not on a display.")
    }
    return display.usableArea
  }

  /// Asks for one placement and returns its result.
  func place(
    _ window: FixtureWindow, at frame: ScreenRect, margin: Double = 0
  ) async throws -> PlacementResult {
    let results = await desktop.place([
      Placement(window: try id(window), frame: frame, margin: margin)
    ])
    try require(results.count == 1, "One placement gave \(results.count) results.")
    return results[0]
  }

  /// Asks for one placement and leaves it to be confirmed.
  func beginPlacing(
    _ window: FixtureWindow, at frame: ScreenRect
  ) async throws -> Task<[PlacementResult], Never> {
    await desktop.beginPlacing([Placement(window: try id(window), frame: frame)])
  }

  /// Asks for one held placement and returns its result.
  func placeHeld(_ window: FixtureWindow, at frame: ScreenRect) async throws -> PlacementResult {
    await desktop.placeHeld(Placement(window: try id(window), frame: frame))
  }

  /// Asks for one resize and returns its result.
  func resizeHeld(
    _ window: FixtureWindow, to frame: ScreenRect, keeping edge: ScreenEdge
  ) async throws -> PlacementResult {
    await desktop.resizeHeld(Placement(window: try id(window), frame: frame), keeping: edge)
  }

  /// For what is asked of a window without waiting for it.
  func requireFrame(of window: FixtureWindow, becomes expected: ScreenRect) async throws {
    try await wait { try await frame(of: window) == expected }
    try await requireFrame(of: window, is: expected)
  }

  /// A closed window is listed for a moment after its app has closed it.
  func waitUntilClosed(_ window: WindowID) async throws {
    try await wait { await desktop.frame(of: window) == nil }
  }

  /// Gives up in silence, so the check that follows says what is wrong.
  func wait(until condition: () async throws -> Bool) async throws {
    let began = ContinuousClock.now
    while .now - began < Self.longestWaitForWindow, try await !condition() {
      try await Task.sleep(for: .milliseconds(20))
    }
  }

  func requireFrame(of window: FixtureWindow, is expected: ScreenRect) async throws {
    let actual = try await frame(of: window)
    try require(
      actual == expected,
      "The \(window) window is at \(actual.map(String.init) ?? "no place"), not \(String(expected))."
    )
  }
}

extension ScreenRect {
  /// A point measured from the top-left corner.
  func point(right: Double, down: Double) -> ScreenPoint {
    ScreenPoint(x: x + right, y: y + down)
  }
}

extension String {
  init(_ rect: ScreenRect) {
    self = "(\(rect.x), \(rect.y), \(rect.width) x \(rect.height))"
  }
}
