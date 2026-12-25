import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Moving to another display")
@MainActor
struct DisplayMoveTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let main: Display
  /// Twice the size of the main display, to its right.
  private let large: Display

  init() throws {
    main = try Self.display("main", [0, 30, 1500, 900])
    large = try Self.display("large", [1500, 0, 3000, 1800])
  }

  private static func display(_ name: String, _ area: [Double]) throws -> Display {
    let area = try ScreenRect(x: area[0], y: area[1], width: area[2], height: area[3])
    return Display(
      id: DisplayID(rawValue: name), bounds: area, usableArea: area, currentSpace: nil)
  }

  private func rect(_ values: [Double]) throws -> ScreenRect {
    try ScreenRect(x: values[0], y: values[1], width: values[2], height: values[3])
  }

  private func desktop(
    window frame: [Double] = [150, 120, 750, 450], displays: [Display]? = nil,
    sizing: SimulatedWindow.Sizing = .any
  ) throws -> SimulatedDesktop {
    SimulatedDesktop(
      displays: displays ?? [main, large],
      windows: [SimulatedWindow(id: window, app: editor, frame: try rect(frame), sizing: sizing)],
      focusedWindow: window)
  }

  private func frames(_ desktop: SimulatedDesktop) async -> [ScreenRect] {
    await desktop.snapshot().windows.map(\.frame)
  }

  @Test("a window in no zone keeps its relative place and size")
  func keepsItsRelativePlace() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToDisplay(.next))

    #expect(outcome == .done)
    #expect(await frames(desktop) == [try rect([1800, 180, 1500, 900])])
  }

  @Test(
    "previous and next go left to right, then top to bottom, and round again",
    arguments: [
      ("top", DisplayTarget.previous, "left"), ("top", .next, "bottom"),
      ("bottom", .next, "right"), ("right", .next, "left"), ("left", .previous, "right"),
    ])
  func followsTheOrder(start: String, target: DisplayTarget, end: String) async throws {
    // Listed out of order, so that the order can only come from where the displays are.
    let displays = [
      try Self.display("bottom", [0, 900, 1000, 900]),
      try Self.display("right", [1000, 0, 1000, 900]),
      try Self.display("top", [0, 0, 1000, 900]),
      try Self.display("left", [-1000, 300, 1000, 900]),
    ]
    let source = try #require(displays.first { $0.id.rawValue == start }).usableArea
    let destination = try #require(displays.first { $0.id.rawValue == end }).usableArea
    let desktop = try desktop(
      window: [source.x + 100, source.y + 100, 500, 450], displays: displays)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(await arranger.perform(.moveToDisplay(target)) == .done)
    let expected = [destination.x + 100, destination.y + 100, 500, 450]
    #expect(await frames(desktop) == [try rect(expected)])
  }

  @Test(
    "with one display there is nothing to do",
    arguments: [DisplayTarget.previous, .next, .display(DisplayID(rawValue: "main"))])
  func hasNoOtherDisplay(target: DisplayTarget) async throws {
    let desktop = try desktop(displays: [main])
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(await arranger.perform(.moveToDisplay(target)) == .nothingToDo(.noOtherDisplay))
    #expect(await frames(desktop) == [try rect([150, 120, 750, 450])])
  }

  @Test("a named display takes the window, and the one it is on leaves it where it is")
  func movesToANamedDisplay() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(
      await arranger.perform(.moveToDisplay(.display(main.id))) == .nothingToDo(.noOtherDisplay))
    #expect(await arranger.perform(.moveToDisplay(.display(large.id))) == .done)
    #expect(await frames(desktop) == [try rect([1800, 180, 1500, 900])])
  }

  @Test("a display that is not connected moves nothing")
  func reportsMissingDisplay() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToDisplay(.display(DisplayID(rawValue: "unplugged"))))

    #expect(outcome == .nothingToDo(.noSuchDisplay))
    #expect(await frames(desktop) == [try rect([150, 120, 750, 450])])
  }

  @Test("a window put in a zone is still in it when it took a larger size than the zone")
  func keepsTheZoneOfAnAdjustedWindow() async throws {
    let desktop = try desktop(sizing: .atLeast(width: 700, height: 400))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.moveToZone(2, nil))

    #expect(await arranger.perform(.moveToDisplay(.next)) == .done)

    // Zone 2 of the large display, not the 700 points it had carried across at that size.
    #expect(await frames(desktop) == [try rect([2500, 0, 1000, 1800])])
  }

  @Test("a window the person moved out of its zone keeps its relative place")
  func forgetsTheZoneOfAMovedWindow() async throws {
    let desktop = try desktop(sizing: .atLeast(width: 700, height: 400))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.move(window, to: try rect([150, 120, 750, 450]))

    #expect(await arranger.perform(.moveToDisplay(.next)) == .done)

    #expect(await frames(desktop) == [try rect([1800, 180, 1500, 900])])
  }

  @Test("a window in a zone is still in it after a size step it could not take")
  func keepsTheZoneAfterARefusedResize() async throws {
    let desktop = try desktop(sizing: .atLeast(width: 700, height: 900))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.moveToZone(2, nil))
    _ = await arranger.perform(.position(.smaller))

    #expect(await arranger.perform(.moveToDisplay(.next)) == .done)

    #expect(await frames(desktop) == [try rect([2500, 0, 1000, 1800])])
  }

  @Test("restore last brings a window back from the other display")
  func restoresAfterADisplayMove() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.moveToDisplay(.next))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames(desktop) == [try rect([150, 120, 750, 450])])
  }
}
