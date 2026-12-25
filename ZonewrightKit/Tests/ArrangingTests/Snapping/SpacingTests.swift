import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Gap and margin in every placement")
@MainActor
struct SpacingTests {
  /// A gap of 10 and a margin of 20, so of 1500 by 900 points at (0, 30) the inner 1460 by 860 at
  /// (20, 50) is for windows. The columns are 480 wide.
  private func bench(
    frame: [Double] = [100, 100, 800, 600], sizing: SimulatedWindow.Sizing = .any
  ) throws -> ZoneBench {
    let bench = try ZoneBench(frame: frame, sizing: sizing)
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    return bench
  }

  private nonisolated static let positions: [(position: FixedPosition, expected: [Double])] = [
    (FixedPosition.leftHalf, [20.0, 50, 725, 860]), (.rightHalf, [755, 50, 725, 860]),
    (.topHalf, [20, 50, 1460, 425]), (.bottomHalf, [20, 485, 1460, 425]),
    (.firstThird, [20, 50, 480, 860]), (.centerThird, [510, 50, 480, 860]),
    (.lastThird, [1000, 50, 480, 860]), (.fill, [20, 50, 1460, 860]),
    (.almostMaximize, [93, 93, 1314, 774]), (.maximizeHeight, [100, 50, 800, 860]),
    (.maximizeWidth, [20, 100, 1460, 600]),
  ]

  @Test(
    "each position keeps them",
    arguments: positions)
  func positionsKeepThem(position: FixedPosition, expected: [Double]) async throws {
    let bench = try bench()

    #expect(await bench.perform(.position(position)) == .done)

    #expect(await bench.frame() == (try ScreenRect(expected)))
  }

  @Test("a window that gets larger or is centered stays within the margin")
  func staysWithinTheMargin() async throws {
    let large = try bench(frame: [0, 30, 1500, 900])
    #expect(await large.perform(.position(.center)) == .done)
    #expect(await large.frame() == (try ScreenRect([20, 50, 1460, 860])))

    let growing = try bench(frame: [30, 60, 1450, 850])
    #expect(await growing.perform(.position(.larger)) == .done)
    #expect(await growing.frame() == (try ScreenRect([20, 50, 1460, 860])))
  }

  @Test("zones keep them, by number and by step, expand, shrink and swap")
  func zoneActionsKeepThem() async throws {
    let bench = try bench()

    await bench.setUp(.moveToZone(1, nil))
    #expect(await bench.frame() == (try ScreenRect([20, 50, 480, 860])))
    await bench.setUp(.step(.right))
    #expect(await bench.frame() == (try ScreenRect([510, 50, 480, 860])))
    await bench.setUp(.expand(.right))
    #expect(await bench.frame() == (try ScreenRect([510, 50, 970, 860])))
    await bench.setUp(.shrink(.left))
    #expect(await bench.frame() == (try ScreenRect([1000, 50, 480, 860])))
    await bench.setUp(.swap(.left))
    #expect(await bench.frame() == (try ScreenRect([510, 50, 480, 860])))
  }

  @Test(
    "a window keeps its zone when the gap and margin change, and the next move uses the new ones")
  func keepsItsZoneThroughAChange() async throws {
    let bench = try bench()
    bench.arranger.snapSettings.spacing = Spacing(gap: 40, margin: 40)
    await bench.setUp(.moveToZone(1, nil))

    bench.arranger.snapSettings.spacing = Spacing(gap: 0, margin: 0)
    #expect(await bench.perform(.step(.right)) == .done)

    #expect(await bench.frame() == (try ScreenRect([500, 30, 500, 900])))
  }

  @Test("a window goes to another display with them")
  func movesToAnotherDisplay() async throws {
    let bench = try bench()
    await bench.setUp(.position(.rightHalf), .moveToDisplay(.next))

    #expect(await bench.frame() == (try ScreenRect([2255, 20, 725, 860])))
  }

  @Test("a window that will not get small enough keeps the margin too, if the display has room")
  func adjustedWindowsKeepTheMargin() async throws {
    let bench = try bench(sizing: .atLeast(width: 700, height: 500))
    #expect(
      await bench.perform(.moveToZone(3, nil))
        == .adjusted([
          Placement(window: bench.window, frame: try ScreenRect([780, 50, 700, 860]))
        ]))

    let wide = try self.bench(sizing: .atLeast(width: 1490, height: 500))
    _ = await wide.perform(.moveToZone(3, nil))
    // Too wide for the margin, but not for the display.
    #expect(await wide.frame() == (try ScreenRect([10, 50, 1490, 860])))
  }

  @Test("a layout made from windows with a gap and margin has zones that touch")
  func capturesZonesThatTouch() async throws {
    let bench = try ZoneBench(layout: .halves)
    let main = DisplayID(rawValue: "main")
    bench.arranger.snapSettings.spacing = Spacing(gap: 40, margin: 40)
    let other = try bench.open(11, at: [200, 200, 300, 300])
    await bench.setUp(.moveToZone(1, nil), .snap(other, [Layout.halves.zones[1].id], main))

    let zones = try await bench.arranger.zonesFromWindows(on: main)

    let area = try ScreenRect([0, 30, 1500, 900])
    #expect(
      try zones.map { $0.frame(in: area) } == [
        ScreenRect([0, 30, 750, 900]), ScreenRect([750, 30, 750, 900]),
      ])
  }

  @Test("restore puts a window back exactly, also outside the margin")
  func restoresExactly() async throws {
    let bench = try bench(frame: [0, 30, 700, 500])
    await bench.setUp(.moveToZone(2, nil), .position(.restoreLast))

    #expect(await bench.frame() == (try ScreenRect([0, 30, 700, 500])))
  }
}
