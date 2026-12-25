import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Step to the next zone")
@MainActor
struct StepTests {
  @Test("a step to the right takes the focused window from zone 1 to zone 2")
  func stepsRight() async throws {
    let bench = try ZoneBench()
    await bench.setUp(.moveToZone(1, nil))

    #expect(await bench.perform(.step(.right)) == .done)

    #expect(try await bench.frame() == ScreenRect([500, 30, 500, 900]))
  }

  @Test("up and down go from row to row")
  func stepsDown() async throws {
    let bench = try ZoneBench(layout: .grid())
    await bench.setUp(.moveToZone(2, nil))

    #expect(await bench.perform(.step(.down)) == .done)
    #expect(try await bench.frame() == ScreenRect([750, 480, 750, 450]))
    #expect(await bench.perform(.step(.up)) == .done)
    #expect(try await bench.frame() == ScreenRect([750, 30, 750, 450]))
  }

  @Test("at the edge of the display the window stays, though there is another display")
  func staysAtTheEdge() async throws {
    let bench = try ZoneBench()
    await bench.setUp(.moveToZone(3, nil))

    #expect(await bench.perform(.step(.right)) == .nothingToDo(.noZoneThatWay))

    #expect(try await bench.frame() == ScreenRect([1000, 30, 500, 900]))
  }

  @Test("a window in no zone goes to the nearest one of the display it is on")
  func entersTheNearestZone() async throws {
    let bench = try ZoneBench(frame: [2300, 100, 600, 500])

    #expect(await bench.perform(.step(.left)) == .done)

    #expect(try await bench.frame() == ScreenRect([2500, 0, 500, 900]))
  }

  @Test("a window that something else put in a zone counts as in it")
  func countsWindowsSnappedElsewhere() async throws {
    let bench = try ZoneBench(frame: [501, 30, 498, 885])

    #expect(await bench.perform(.step(.right)) == .done)

    #expect(try await bench.frame() == ScreenRect([1000, 30, 500, 900]))
  }

  @Test("a window whose minimum size covers more than its zone still steps one zone at a time")
  func stepsWithAMinimumSize() async throws {
    // Wider than two columns, so its frame alone does not say which zone it is in.
    let bench = try ZoneBench(sizing: .atLeast(width: 1100, height: 400))
    let left = Placement(window: bench.window, frame: try ScreenRect([0, 30, 1100, 900]))
    let right = Placement(window: bench.window, frame: try ScreenRect([400, 30, 1100, 900]))
    #expect(await bench.perform(.moveToZone(1, nil)) == .adjusted([left]))

    // The second and the third zone both leave it against the right edge.
    #expect(await bench.perform(.step(.right)) == .adjusted([right]))
    #expect(await bench.perform(.step(.right)) == .adjusted([right]))
    #expect(await bench.perform(.step(.right)) == .nothingToDo(.noZoneThatWay))
    #expect(await bench.perform(.step(.left)) == .adjusted([right]))
    #expect(await bench.perform(.step(.left)) == .adjusted([left]))
  }

  @Test("a window with a fixed size smaller than the zones steps through them")
  func stepsWithAFixedSize() async throws {
    let bench = try ZoneBench(frame: [100, 100, 420, 300], sizing: .fixed)

    for x in [0.0, 500, 1000] {
      let placed = Placement(window: bench.window, frame: try ScreenRect([x, 30, 420, 300]))
      #expect(await bench.perform(.step(.right)) == .adjusted([placed]))
    }
  }

  @Test("restore brings back the frame from before the first step")
  func keepsTheFreeFrame() async throws {
    let bench = try ZoneBench()
    await bench.setUp(.step(.right), .step(.right), .step(.right), .step(.left))

    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("with one zone the window goes in and then stays")
  func fillsTheOnlyZone() async throws {
    let bench = try ZoneBench(layout: .columns(1))

    #expect(await bench.perform(.step(.down)) == .done)
    #expect(await bench.perform(.step(.down)) == .nothingToDo(.noZoneThatWay))
    #expect(try await bench.frame() == ScreenRect([0, 30, 1500, 900]))
  }

  @Test("with no focused window or no access nothing moves")
  func reportsWhatIsMissing() async throws {
    let bench = try ZoneBench()
    bench.desktop.setAccess(.none)
    #expect(await bench.perform(.step(.right)) == .needsAccess([]))
    bench.desktop.setAccess(.allApps)
    bench.desktop.close(bench.window)
    #expect(await bench.perform(.step(.right)) == .nothingToDo(.noFocusedWindow))
  }
}
