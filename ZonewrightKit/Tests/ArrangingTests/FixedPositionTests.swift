import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Fixed positions")
@MainActor
struct FixedPositionTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)

  /// A desktop with one window, on a display whose usable area is 1500 by 900 unless another is given.
  private func desktop(
    window frame: [Double] = [100, 100, 800, 600], area: [Double] = [0, 30, 1500, 900],
    sizing: SimulatedWindow.Sizing = .any
  ) throws -> SimulatedDesktop {
    SimulatedDesktop(
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), bounds: try rect(area), usableArea: try rect(area),
          currentSpace: nil)
      ],
      windows: [SimulatedWindow(id: window, app: editor, frame: try rect(frame), sizing: sizing)],
      focusedWindow: window)
  }

  private func rect(_ values: [Double]) throws -> ScreenRect {
    try ScreenRect(x: values[0], y: values[1], width: values[2], height: values[3])
  }

  private func perform(
    _ position: FixedPosition, on desktop: SimulatedDesktop
  ) async -> (outcome: Outcome, frames: [ScreenRect]) {
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    let outcome = await arranger.perform(.position(position))
    return (outcome, await desktop.snapshot().windows.map(\.frame))
  }

  @Test(
    "thirds are columns on a wide or square display and rows on a tall one",
    arguments: [
      (FixedPosition.firstThird, [0.0, 30, 1500, 900], [0.0, 30, 500, 900]),
      (.centerThird, [0, 30, 1500, 900], [500, 30, 500, 900]),
      (.lastThird, [0, 30, 1500, 900], [1000, 30, 500, 900]),
      (.firstThird, [0, 25, 900, 1500], [0, 25, 900, 500]),
      (.centerThird, [0, 25, 900, 1500], [0, 525, 900, 500]),
      (.lastThird, [0, 25, 900, 1500], [0, 1025, 900, 500]),
      (.lastThird, [0, 30, 900, 900], [600, 30, 300, 900]),
    ])
  func placesThirds(position: FixedPosition, area: [Double], expected: [Double]) async throws {
    let result = await perform(position, on: try desktop(area: area))

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "fill takes the usable area, and almost maximize 90 percent of it in the middle",
    arguments: [
      (FixedPosition.fill, [0.0, 30, 1500, 900]),
      (.almostMaximize, [75, 75, 1350, 810]),
    ])
  func fillsTheDisplay(position: FixedPosition, expected: [Double]) async throws {
    let result = await perform(position, on: try desktop())

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "center keeps the size, up to that of the display, and uses whole points",
    arguments: [
      ([100.0, 100, 800, 600], [350.0, 180, 800, 600]),
      ([0, 0, 801, 601], [350, 180, 801, 601]),
      ([0, 0, 2000, 1000], [0, 30, 1500, 900]),
    ])
  func centers(window frame: [Double], expected: [Double]) async throws {
    let result = await perform(.center, on: try desktop(window: frame))

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "maximize height and width change one direction and keep the window on the display",
    arguments: [
      (FixedPosition.maximizeHeight, [100.0, 100, 800, 600], [100.0, 30, 800, 900]),
      (.maximizeHeight, [1200, 100, 800, 600], [700, 30, 800, 900]),
      (.maximizeWidth, [100, 100, 800, 600], [0, 100, 1500, 600]),
      (.maximizeWidth, [100, 600, 800, 600], [0, 330, 1500, 600]),
      (.maximizeWidth, [100, 0, 800, 600], [0, 30, 1500, 600]),
    ])
  func maximizesOneDirection(
    position: FixedPosition, window frame: [Double], expected: [Double]
  ) async throws {
    let result = await perform(position, on: try desktop(window: frame))

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "larger and smaller step by a tenth of the display around the window's middle",
    arguments: [
      (FixedPosition.larger, [100.0, 100, 800, 600], [25.0, 55, 950, 690]),
      (.larger, [0, 30, 800, 600], [0, 30, 950, 690]),
      (.larger, [10, 40, 1450, 880], [0, 30, 1500, 900]),
      (.smaller, [100, 100, 800, 600], [175, 145, 650, 510]),
    ])
  func steps(position: FixedPosition, window frame: [Double], expected: [Double]) async throws {
    let result = await perform(position, on: try desktop(window: frame))

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "smaller stops at a quarter of the display each way, and never makes a window larger",
    arguments: [
      ([500.0, 300, 405, 245], [515.0, 310, 375, 225]),
      ([500, 300, 200, 100], [500, 300, 200, 100]),
      ([500, 300, 200, 600], [500, 345, 200, 510]),
    ])
  func stopsAtTheSmallestSize(window frame: [Double], expected: [Double]) async throws {
    let result = await perform(.smaller, on: try desktop(window: frame))

    #expect(result.outcome == .done)
    #expect(result.frames == [try rect(expected)])
  }

  @Test(
    "larger and smaller leave a window that keeps its size where it is, however often",
    arguments: [
      (
        FixedPosition.smaller, SimulatedWindow.Sizing.atLeast(width: 800, height: 600),
        [100.0, 100, 800, 600]
      ),
      (.larger, .fixed, [400, 200, 800, 600]),
    ])
  func staysWhenTheSizeIsRefused(
    position: FixedPosition, sizing: SimulatedWindow.Sizing, window frame: [Double]
  ) async throws {
    let desktop = try desktop(window: frame, sizing: sizing)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    let start = try rect(frame)

    for _ in 1...5 {
      let outcome = await arranger.perform(.position(position))

      #expect(outcome == .adjusted([Placement(window: window, frame: start)]))
      #expect(await desktop.snapshot().windows.map(\.frame) == [start])
    }
  }

  @Test("a window that gives only part of a step stays around the same middle")
  func keepsTheMiddleOfAPartStep() async throws {
    let desktop = try desktop(sizing: .atLeast(width: 700, height: 400))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    let expected = try rect([150, 145, 700, 510])

    let outcome = await arranger.perform(.position(.smaller))

    #expect(outcome == .adjusted([Placement(window: window, frame: expected)]))
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await desktop.snapshot().windows.map(\.frame) == [try rect([100, 100, 800, 600])])
  }

  /// A tenth of the last two is not an even number of points, so their halves are not whole. The
  /// middle one only has a tenth that is not whole.
  @Test(
    "smaller undoes larger",
    arguments: [
      [0.0, 30, 1500, 900], [0, 30, 1512, 944], [0, 33, 1470, 923], [0, 30, 1505, 945],
    ])
  func goesBackAndForth(area: [Double]) async throws {
    let desktop = try desktop(window: [101, 103, 801, 601], area: area)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    _ = await arranger.perform(.position(.larger))
    _ = await arranger.perform(.position(.smaller))

    #expect(await desktop.snapshot().windows.map(\.frame) == [try rect([101, 103, 801, 601])])
  }

  @Test("restore last gives back the frame from before several steps")
  func restoresAfterSeveralSteps() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.position(.larger))
    _ = await arranger.perform(.position(.larger))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await desktop.snapshot().windows.map(\.frame) == [try rect([100, 100, 800, 600])])
  }

  @Test("with no display to work on nothing moves")
  func needsADisplay() async throws {
    let desktop = SimulatedDesktop(
      displays: [],
      windows: [SimulatedWindow(id: window, app: editor, frame: try rect([100, 100, 800, 600]))],
      focusedWindow: window)

    let result = await perform(.fill, on: desktop)

    #expect(result.outcome == .nothingToDo(.noSuchDisplay))
    #expect(result.frames == [try rect([100, 100, 800, 600])])
  }
}
