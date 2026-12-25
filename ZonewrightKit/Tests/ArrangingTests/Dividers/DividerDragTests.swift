import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Drag a divider")
@MainActor
struct DividerDragTests {
  @Test("both windows are resized to the pointer, and nothing else moves")
  func resizesBothSides() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()

    try await bench.dragDivider(from: 502, to: 602)

    #expect(
      try await bench.frames() == [
        ScreenRect(x: 0, y: 30, width: 600, height: 900),
        ScreenRect(x: 600, y: 30, width: 400, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
  }

  @Test("the line stops where a window has its smallest size, while the button is still down")
  func stopsAtTheSmallestSize() async throws {
    let bench = try DividerBench(sizing: [1: .atLeast(width: 400, height: 300)])
    try await bench.snapAll()

    try await bench.grabDivider(from: 500, to: 900)

    try await bench.waitUntil { bench.arranger.dividerHandle?.frame.x == 595 }
    let stopped = try [
      ScreenRect(x: 0, y: 30, width: 600, height: 900),
      ScreenRect(x: 600, y: 30, width: 400, height: 900),
      ScreenRect(x: 1000, y: 30, width: 500, height: 900),
    ]
    try await bench.waitUntil { await bench.frames() == stopped }
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(await bench.frames() == stopped)
  }

  @Test("the other way it stops at the smallest size of the window before the line")
  func stopsAtTheSmallestSizeTheOtherWay() async throws {
    let bench = try DividerBench(sizing: [0: .atLeast(width: 300, height: 300)])
    try await bench.snapAll()

    try await bench.dragDivider(from: 500, to: 100)

    #expect(
      try await bench.frames() == [
        ScreenRect(x: 0, y: 30, width: 300, height: 900),
        ScreenRect(x: 300, y: 30, width: 700, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
  }

  @Test("the line stops where a window at it would grow over one that is not")
  func stopsAtOtherWindows() async throws {
    let bench = try DividerBench(layout: try Self.unevenLayout())
    try await bench.snapAll()

    try await bench.grabDivider(from: 500, to: 700)

    #expect(bench.arranger.dividerHandle?.frame.x == 595)
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(try await bench.frames() == Self.unevenFramesAtTheStop())
  }

  @Test("it still stops there after a window has shown its smallest size in the same drag")
  func stopsAtOtherWindowsAfterASmallestSize() async throws {
    let bench = try DividerBench(
      sizing: [0: .atLeast(width: 300, height: 300)], layout: try Self.unevenLayout())
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 100)
    try await bench.waitUntil { bench.arranger.dividerHandle?.frame.x == 295 }

    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))

    #expect(bench.arranger.dividerHandle?.frame.x == 595)
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(try await bench.frames() == Self.unevenFramesAtTheStop())
  }

  @Test("a smallest size is remembered, so the next drag does not ask for less")
  func remembersTheSmallestSize() async throws {
    let bench = try DividerBench(sizing: [1: .atLeast(width: 400, height: 300)])
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 900)
    try await bench.dragDivider(from: 600, to: 500)
    let asked = bench.desktop.resizes.count

    try await bench.dragDivider(from: 500, to: 900)

    let widths = bench.desktop.resizes.dropFirst(asked)
      .filter { $0.window == bench.middle }.map(\.frame.width)
    #expect(widths == [400])
  }

  @Test("a smallest size already seen when the window was snapped counts from the first drag")
  func learnsFromSnapping() async throws {
    let bench = try DividerBench(sizing: [1: .atLeast(width: 600, height: 300)])
    try await bench.snapAll()
    // The middle window took 600, so it is snapped over the last two columns to line up again.
    _ = await bench.arranger.perform(
      .snap(bench.middle, [bench.zones[1], bench.zones[2]], bench.main.id))

    try await bench.dragDivider(from: 500, to: 1200)

    #expect(await bench.frames()[1].x == 900)
    #expect(bench.desktop.resizes.allSatisfy { $0.window != bench.middle || $0.frame.width >= 600 })
  }

  @Test("a window that has been smaller since is asked again how small it gets")
  func forgetsASmallestSizeThatNoLongerHolds() async throws {
    // The second column once more, only 300 wide.
    let narrow = Zone(bounds: try FractionalRect(x: 1.0 / 3, y: 0, width: 0.2, height: 1))
    let layout = try Layout(name: "Columns", zones: Layout.threeColumns.zones + [narrow])
    let bench = try DividerBench(
      sizing: [1: .atLeast(width: 400, height: 300)], layout: layout)
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 900)
    #expect(await bench.frames()[1].width == 400)
    _ = await bench.arranger.perform(.resetZoneSizes)

    // As when its sidebar is closed.
    bench.desktop.open([
      SimulatedWindow(
        id: bench.middle, app: DividerBench.apps[1], frame: await bench.frames()[1],
        sizing: .atLeast(width: 200, height: 300))
    ])
    _ = await bench.arranger.perform(.snap(bench.middle, [narrow.id], bench.main.id))
    try await bench.dragDivider(from: 500, to: 900)

    // 200 wide, up to where its zone ends at 800.
    #expect(try await bench.frames()[1] == ScreenRect(x: 600, y: 30, width: 200, height: 900))
    #expect(await bench.frames()[0].width == 600)
  }

  /// A tall window up to 500, a short one beside its upper half, and one beside its lower half that
  /// begins at 600, too far away to be at the line.
  private static func unevenLayout() throws -> Layout {
    try Layout(
      name: "Uneven",
      zones: [
        Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1.0 / 3, height: 1)),
        Zone(bounds: try FractionalRect(x: 1.0 / 3, y: 0, width: 2.0 / 3, height: 0.5)),
        Zone(bounds: try FractionalRect(x: 0.4, y: 0.5, width: 0.6, height: 0.5)),
      ])
  }

  /// With the tall window grown up to the one beside its lower half.
  private static func unevenFramesAtTheStop() throws -> [ScreenRect] {
    try [
      ScreenRect(x: 0, y: 30, width: 600, height: 900),
      ScreenRect(x: 600, y: 30, width: 900, height: 450),
      ScreenRect(x: 600, y: 480, width: 900, height: 450),
    ]
  }
}
