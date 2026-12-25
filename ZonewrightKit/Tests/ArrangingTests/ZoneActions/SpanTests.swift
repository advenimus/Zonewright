import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Expand and shrink by zones")
@MainActor
struct SpanTests {
  @Test("expanding takes in the next zone, and shrinking gives one up")
  func expandsAndShrinks() async throws {
    let bench = try ZoneBench()
    await bench.setUp(.moveToZone(1, nil))

    #expect(await bench.perform(.expand(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect([0, 30, 1000, 900]))
    #expect(await bench.perform(.expand(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect([0, 30, 1500, 900]))
    #expect(await bench.perform(.expand(.right)) == .nothingToDo(.noZoneThatWay))

    #expect(await bench.perform(.shrink(.left)) == .done)
    #expect(try await bench.frame() == ScreenRect([500, 30, 1000, 900]))
    #expect(await bench.perform(.shrink(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect([500, 30, 500, 900]))
    #expect(await bench.perform(.shrink(.right)) == .nothingToDo(.noZoneToGiveUp))
    #expect(try await bench.frame() == ScreenRect([500, 30, 500, 900]))
  }

  @Test("a window with a minimum size gives up a zone though it stays larger than what is left")
  func shrinksWithAMinimumSize() async throws {
    let bench = try ZoneBench(sizing: .atLeast(width: 1100, height: 400))
    _ = await bench.perform(.moveToZone(1, nil))
    let wide = Placement(window: bench.window, frame: try ScreenRect([0, 30, 1100, 900]))

    #expect(await bench.perform(.expand(.right)) == .adjusted([wide]))
    #expect(await bench.perform(.shrink(.right)) == .adjusted([wide]))
    #expect(await bench.perform(.shrink(.right)) == .nothingToDo(.noZoneToGiveUp))
    #expect(await bench.perform(.expand(.right)) == .adjusted([wide]))
  }

  @Test("restore brings back the frame from before the window was in a zone")
  func keepsTheFreeFrame() async throws {
    let bench = try ZoneBench()
    await bench.setUp(.moveToZone(1, nil), .expand(.right), .expand(.right), .shrink(.left))

    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("a free window expands into the nearest zone and has none to give up")
  func startsFromNoZone() async throws {
    let bench = try ZoneBench()

    #expect(await bench.perform(.shrink(.left)) == .nothingToDo(.noZoneToGiveUp))
    #expect(await bench.frame() == bench.free)
    #expect(await bench.perform(.expand(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect([0, 30, 500, 900]))
  }
}
