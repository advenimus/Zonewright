import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("The Space changes while a window is dragged")
@MainActor
struct SpaceDragTests {
  /// Picks the window up and holds it over the middle of the main display, with the zones showing.
  private func dragging(
    holding keys: ModifierKeys = .shift, spacing: Spacing = Spacing()
  ) async throws -> SpaceBench {
    let bench = try SpaceBench()
    bench.arranger.snapSettings.spacing = spacing
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    try await bench.start()
    bench.desktop.press(at: ScreenPoint(x: 300, y: 110), holding: [])
    try await bench.waitUntil { bench.desktop.isInputHandled }
    for x in [320.0, 500, 700] {
      bench.desktop.drag(to: ScreenPoint(x: x, y: 400), holding: keys)
      try await bench.waitUntil { bench.desktop.isInputHandled }
      try await Task.sleep(for: .milliseconds(40))
    }
    try await bench.waitUntil { keys.isEmpty || !self.zones(of: bench).isEmpty }
    return bench
  }

  private func zones(of bench: SpaceBench) -> [ZoneID] {
    let overlay = bench.arranger.overlays.first { $0.display == bench.main.id && $0.isShown }
    return overlay?.zones.map(\.id) ?? []
  }

  @Test("the zones of the new Space show, and the window lands in one of them")
  func followsTheSpace() async throws {
    let bench = try await dragging()
    defer { bench.stop() }
    #expect(zones(of: bench) == Layout.threeColumns.zones.map(\.id))

    try await bench.show(bench.code)

    #expect(zones(of: bench) == Layout.halves.zones.map(\.id))
    bench.desktop.release(at: ScreenPoint(x: 700, y: 400), holding: .shift)
    let half = try ScreenRect(x: 600, y: 0, width: 600, height: 800)
    for _ in 0..<1000 where await bench.frame() != half {
      try await Task.sleep(for: .milliseconds(2))
    }
    #expect(await bench.frame() == half)
  }

  @Test("the target in the new Space keeps the gap and margin")
  func keepsTheSpacing() async throws {
    let bench = try await dragging(spacing: Spacing(gap: 10, margin: 20))
    defer { bench.stop() }

    try await bench.show(bench.code)

    let overlay = bench.arranger.overlays.first { $0.display == bench.main.id }
    #expect(overlay?.targetFrame == (try ScreenRect(x: 605, y: 20, width: 575, height: 760)))
  }

  @Test("a window held at an edge gets no half of a display that turns to a full-screen window")
  func hidesTheEdgeInFullScreen() async throws {
    let bench = try await dragging(holding: [])
    defer { bench.stop() }
    bench.desktop.drag(to: ScreenPoint(x: 1199, y: 400), holding: [])
    try await bench.waitUntil { !bench.arranger.overlays.filter(\.isShown).isEmpty }

    try await bench.show(bench.film)

    #expect(bench.arranger.overlays.filter(\.isShown).isEmpty)
    bench.desktop.drag(to: ScreenPoint(x: 1199, y: 420), holding: [])
    try await Task.sleep(for: .milliseconds(300))
    #expect(bench.arranger.overlays.filter(\.isShown).isEmpty)
  }

  @Test("no zones show on a display that turns to a full-screen window")
  func hidesZonesInFullScreen() async throws {
    let bench = try await dragging()
    defer { bench.stop() }

    try await bench.show(bench.film)

    #expect(zones(of: bench).isEmpty)
    let main = bench.arranger.overlays.first { $0.display == bench.main.id }
    #expect(main?.isShown == false)
    let left = bench.arranger.overlays.first { $0.display == bench.left.id }
    #expect(left?.isShown == true)
  }

  @Test("the zones fit the usable area the display has in the new Space")
  func followsTheUsableArea() async throws {
    let bench = try await dragging()
    defer { bench.stop() }
    try bench.library.assign(nil, to: bench.code, on: bench.main.id)
    let lower = try ScreenRect(x: 0, y: 40, width: 1200, height: 760)

    bench.desktop.connect([
      Display(
        id: bench.main.id, bounds: bench.main.bounds, usableArea: lower,
        currentSpace: bench.code, spaces: bench.main.spaces),
      bench.left,
    ])
    try await bench.waitUntil { !bench.announced.isEmpty }

    let overlay = bench.arranger.overlays.first { $0.display == bench.main.id }
    #expect(overlay?.targetFrame == (try ScreenRect(x: 400, y: 40, width: 400, height: 760)))
  }

  @Test("turning layouts of Spaces off gives the zones of the display")
  func followsTheSetting() async throws {
    let bench = try await dragging()
    defer { bench.stop() }
    try await bench.show(bench.code)

    bench.arranger.usesSpaceLayouts = false

    #expect(zones(of: bench) == Layout.threeColumns.zones.map(\.id))
  }
}
