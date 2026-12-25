import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Restore last")
@MainActor
struct RestoreLastTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let startFrame: ScreenRect
  private let desktop: SimulatedDesktop
  private let arranger: Arranger

  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    desktop = SimulatedDesktop(
      displays: [
        Display(
          id: DisplayID(rawValue: "main"),
          bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
          usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
      ],
      windows: [SimulatedWindow(id: window, app: editor, frame: startFrame)],
      focusedWindow: window)
    arranger = Arranger(desktop: desktop, layout: .threeColumns)
  }

  @Test("a window Zonewright never placed has nothing to restore")
  func reportsNoFreeFrame() async {
    let outcome = await arranger.perform(.position(.restoreLast))

    #expect(outcome == .nothingToDo(.noFreeFrame))
    #expect(await frames() == [startFrame])
  }

  @Test("a window goes back to the frame it had before it was moved into a zone")
  func restoresTheFreeFrame() async {
    _ = await arranger.perform(.moveToZone(2, nil))

    let outcome = await arranger.perform(.position(.restoreLast))

    #expect(outcome == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("moving a window from zone to zone keeps the frame it had before the first")
  func keepsTheFirstFreeFrame() async {
    _ = await arranger.perform(.moveToZone(2, nil))
    _ = await arranger.perform(.moveToZone(3, nil))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a window the person moved or resized since has nothing to restore")
  func leavesAWindowThePersonMoved() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    let chosen = try ScreenRect(x: 500, y: 30, width: 400, height: 900)
    desktop.move(window, to: chosen)

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
    #expect(await frames() == [chosen])
  }

  @Test("placing a window the person moved since makes where it is now its free frame")
  func takesANewFreeFrame() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    let chosen = try ScreenRect(x: 500, y: 30, width: 400, height: 900)
    desktop.move(window, to: chosen)
    _ = await arranger.perform(.moveToZone(3, nil))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [chosen])
  }

  @Test("apps round what they are given, so less than a point off is still where it was put")
  func allowsForRounding() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.move(window, to: try ScreenRect(x: 500.5, y: 30, width: 500, height: 899.5))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a window two points away, as after a shaky click, is still where it was put")
  func allowsForAShakyClick() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.move(window, to: try ScreenRect(x: 502, y: 30, width: 500, height: 900))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a window three points away has been moved")
  func noticesAMoveOfThreePoints() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.move(window, to: try ScreenRect(x: 503, y: 30, width: 500, height: 900))

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("a window that took another size than asked can still be restored")
  func restoresAfterAnAdjustedPlacement() async throws {
    let other = WindowID(rawValue: 2)
    desktop.open([
      SimulatedWindow(
        id: other, app: editor, frame: startFrame, sizing: .atLeast(width: 700, height: 400))
    ])
    desktop.click(other)
    _ = await arranger.perform(.moveToZone(2, nil))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame, startFrame])
  }

  @Test("a restored window is forgotten")
  func forgetsARestoredWindow() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    _ = await arranger.perform(.position(.restoreLast))
    desktop.move(window, to: zone)

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
    #expect(await frames() == [zone])
  }

  @Test("a restore the window refuses can be tried again")
  func keepsTheFreeFrameAfterARefusal() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    desktop.stopResponding(editor)
    #expect(await arranger.perform(.position(.restoreLast)) == .refused(.windowRefused))

    desktop.open([SimulatedWindow(id: window, app: editor, frame: zone)])

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a window that refuses another zone can still go back to its free frame")
  func keepsTheFreeFrameAfterARefusedMove() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    desktop.stopResponding(editor)
    #expect(await arranger.perform(.moveToZone(3, nil)) == .refused(.windowRefused))

    desktop.open([SimulatedWindow(id: window, app: editor, frame: zone)])

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a window that refused its first zone has nothing to restore")
  func remembersNothingOfARefusedMove() async throws {
    desktop.stopResponding(editor)
    #expect(await arranger.perform(.moveToZone(2, nil)) == .refused(.windowRefused))

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("without access to the app a restore asks for it and keeps the free frame")
  func keepsTheFreeFrameWithoutAccess() async {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.setAccess(.apps([]))
    #expect(await arranger.perform(.position(.restoreLast)) == .needsAccess([editor]))
    #expect(arranger.accessRequest == .app(editor))

    desktop.setAccess(.allApps)

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  @Test("a free frame that no display shows any more is restored onto the window's display")
  func keepsARestoredWindowOnScreen() async throws {
    desktop.move(window, to: try ScreenRect(x: 5000, y: 100, width: 800, height: 600))
    _ = await arranger.perform(.moveToZone(2, nil))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    let expected = try ScreenRect(x: 700, y: 100, width: 800, height: 600)
    #expect(await frames() == [expected])
  }

  @Test("that display need not be the first one")
  func keepsARestoredWindowOnASecondDisplay() async throws {
    let left = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1500, y: 0, width: 1500, height: 900),
      usableArea: try ScreenRect(x: -1500, y: 0, width: 1500, height: 900), currentSpace: nil)
    desktop.connect(await desktop.snapshot().displays + [left])
    desktop.move(window, to: try ScreenRect(x: 5000, y: 100, width: 800, height: 600))
    _ = await arranger.perform(.moveToZone(2, left.id))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    let expected = try ScreenRect(x: -800, y: 100, width: 800, height: 600)
    #expect(await frames() == [expected])
  }

  @Test("with several displays it is restored onto the one the window is on, not the first")
  func restoresOntoTheWindowsDisplay() async throws {
    let second = DisplayID(rawValue: "second")
    let start = try ScreenRect(x: 5000, y: 100, width: 800, height: 600)
    let desktop = SimulatedDesktop(
      displays: [
        Display(
          id: DisplayID(rawValue: "main"),
          bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
          usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil),
        Display(
          id: second, bounds: try ScreenRect(x: 1500, y: 0, width: 1200, height: 800),
          usableArea: try ScreenRect(x: 1500, y: 0, width: 1200, height: 800), currentSpace: nil),
      ],
      windows: [SimulatedWindow(id: window, app: editor, frame: start)], focusedWindow: window)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.moveToZone(2, second))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    let expected = try ScreenRect(x: 1900, y: 100, width: 800, height: 600)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test("a closed window is forgotten at the next placement")
  func dropsClosedWindows() async throws {
    let other = WindowID(rawValue: 2)
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.close(window)
    desktop.open([SimulatedWindow(id: other, app: editor, frame: startFrame)])
    desktop.click(other)
    _ = await arranger.perform(.moveToZone(1, nil))

    // The number is used again only here, to see that nothing was kept under it.
    desktop.open([SimulatedWindow(id: window, app: editor, frame: zone)])
    desktop.click(window)

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("a window that is off screen, such as a minimized one, is not forgotten")
  func keepsHiddenWindows() async {
    let other = WindowID(rawValue: 2)
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.hide(window)
    desktop.open([SimulatedWindow(id: other, app: editor, frame: startFrame)])
    desktop.click(other)
    _ = await arranger.perform(.moveToZone(1, nil))
    desktop.close(other)

    desktop.show(window)
    desktop.click(window)

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames() == [startFrame])
  }

  private func frames() async -> [ScreenRect] {
    await desktop.snapshot().windows.map(\.frame)
  }
}
