import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Halves")
@MainActor
struct HalfTests {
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

  @Test("repeating left half gives a half, a third, two thirds and then a half again")
  func cyclesTheLeftHalf() async throws {
    for width in [750.0, 500, 1000, 750] {
      #expect(await arranger.perform(.position(.leftHalf)) == .done)
      let expected = try ScreenRect(x: 0, y: 30, width: width, height: 900)
      #expect(await frames() == [expected])
    }
  }

  @Test(
    "the other halves cycle along their own side",
    arguments: [
      (
        FixedPosition.rightHalf,
        [[750.0, 30, 750, 900], [1000, 30, 500, 900], [500, 30, 1000, 900]]
      ),
      (.topHalf, [[0, 30, 1500, 450], [0, 30, 1500, 300], [0, 30, 1500, 600]]),
      (.bottomHalf, [[0, 480, 1500, 450], [0, 630, 1500, 300], [0, 330, 1500, 600]]),
    ])
  func cyclesAlongItsSide(position: FixedPosition, steps: [[Double]]) async throws {
    for step in steps {
      #expect(await arranger.perform(.position(position)) == .done)
      let expected = try ScreenRect(x: step[0], y: step[1], width: step[2], height: step[3])
      #expect(await frames() == [expected])
    }
  }

  @Test(
    "any other command starts the sizes over, even one that moves nothing",
    arguments: [
      Command.position(.rightHalf), .moveToZone(1, nil), .moveToZone(9, nil),
      .position(.restoreLast), .showPalette,
    ])
  func startsOverAfterAnotherCommand(other: Command) async throws {
    let half = try ScreenRect(x: 0, y: 30, width: 750, height: 900)
    _ = await arranger.perform(.position(.leftHalf))
    _ = await arranger.perform(other)
    // Back where the half left it, so that only the command in between can make the difference.
    desktop.move(window, to: half)

    _ = await arranger.perform(.position(.leftHalf))

    #expect(await frames() == [half])
  }

  @Test("a window the person moved since starts the sizes over")
  func startsOverForAMovedWindow() async throws {
    _ = await arranger.perform(.position(.leftHalf))
    desktop.move(window, to: try ScreenRect(x: 1, y: 30, width: 750, height: 900))

    _ = await arranger.perform(.position(.leftHalf))

    let expected = try ScreenRect(x: 0, y: 30, width: 750, height: 900)
    #expect(await frames() == [expected])
  }

  @Test("another window starts with a half, even where the last one was left")
  func startsOverForAnotherWindow() async throws {
    let other = WindowID(rawValue: 2)
    let half = try ScreenRect(x: 0, y: 30, width: 750, height: 900)
    _ = await arranger.perform(.position(.leftHalf))
    desktop.open([SimulatedWindow(id: other, app: editor, frame: half)])
    desktop.click(other)

    _ = await arranger.perform(.position(.leftHalf))

    #expect(await frames() == [half, half])
  }

  @Test("a window that took another size than asked still goes on to the next one")
  func goesOnAfterAnAdjustedSize() async throws {
    desktop.open([
      SimulatedWindow(
        id: window, app: editor, frame: startFrame, sizing: .atLeast(width: 800, height: 400))
    ])
    _ = await arranger.perform(.position(.leftHalf))
    _ = await arranger.perform(.position(.leftHalf))

    #expect(await arranger.perform(.position(.leftHalf)) == .done)
    let expected = try ScreenRect(x: 0, y: 30, width: 1000, height: 900)
    #expect(await frames() == [expected])
  }

  @Test("a size the window could not take for want of access is given at the next try")
  func keepsItsPlaceWhenAPlacementFails() async throws {
    _ = await arranger.perform(.position(.leftHalf))
    desktop.setAccess(.apps([]))
    #expect(await arranger.perform(.position(.leftHalf)) == .needsAccess([editor]))

    desktop.setAccess(.allApps)
    _ = await arranger.perform(.position(.leftHalf))

    let expected = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    #expect(await frames() == [expected])
  }

  private func frames() async -> [ScreenRect] {
    await desktop.snapshot().windows.map(\.frame)
  }
}
