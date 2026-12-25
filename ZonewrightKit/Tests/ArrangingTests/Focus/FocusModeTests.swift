import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Focus Mode")
@MainActor
struct FocusModeTests {
  @Test("the command dims every window but the focused one by 45 percent, and again takes it away")
  func turnsOnAndOff() async throws {
    let bench = try FocusBench()

    #expect(await bench.arranger.perform(.toggleFocusMode) == .done)

    try await bench.waitUntilDimmed([bench.second, bench.third])
    #expect(bench.desktop.dimStrength == 0.45)

    #expect(await bench.arranger.perform(.toggleFocusMode) == .done)

    try await bench.waitUntil { bench.desktop.dimStrength == nil }
    #expect(!bench.arranger.focusMode.isOn)
  }

  @Test("turning it off while a dimming is still on its way leaves nothing dimmed")
  func turnsOffDuringASlowDimming() async throws {
    let bench = try FocusBench()
    let (hasBegun, begun) = AsyncStream.makeStream(of: Void.self)
    let (mayGoOn, goOn) = AsyncStream.makeStream(of: Void.self)
    // In a task of its own, so that cancelling the look does not let the dimming through.
    let release = Task { for await _ in mayGoOn {} }
    bench.desktop.beforeNextDim {
      begun.finish()
      await release.value
    }
    bench.arranger.focusMode.isOn = true
    for await _ in hasBegun {}
    let (isTakenAway, takenAway) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.beforeNextDim {
      takenAway.yield()
      takenAway.finish()
    }

    bench.arranger.focusMode.isOn = false
    try await Task.sleep(for: .milliseconds(50))
    #expect(bench.desktop.dimsAsked == 1)
    goOn.finish()
    for await _ in isTakenAway {}

    try await bench.waitUntil { bench.desktop.dimStrength == nil }
  }

  @Test("follows the focus to another window, with or without access")
  func followsFocus() async throws {
    let bench = try FocusBench(access: .none)
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntilDimmed([bench.second, bench.third])

    bench.desktop.click(bench.second)

    try await bench.waitUntilDimmed([bench.first, bench.third])
  }

  @Test("a new strength shows at once")
  func followsTheStrength() async throws {
    let bench = try FocusBench()
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntil { bench.desktop.dimStrength == 0.45 }

    bench.arranger.focusMode.strength = 0.7

    try await bench.waitUntil { bench.desktop.dimStrength == 0.7 }
  }

  @Test("keeps the last window bright while nothing has the focus")
  func keepsTheLastWindow() async throws {
    let bench = try FocusBench()
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntilDimmed([bench.second, bench.third])

    bench.desktop.focusNothing()
    bench.arranger.focusMode.strength = 0.6

    try await bench.waitUntil { bench.desktop.dimStrength == 0.6 }
    #expect(bench.desktop.dimmedWindows == [bench.second, bench.third])
  }

  @Test("while nobody touches the Mac it asks for the window in use about once a second")
  func rarelyLooksWhenIdle() async throws {
    let bench = try FocusBench()
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntilDimmed([bench.second, bench.third])
    let before = bench.desktop.dimsAsked

    try await Task.sleep(for: .milliseconds(1500))

    #expect(bench.desktop.dimsAsked - before <= 2)
  }

  @Test("follows the focus closely again after a key, however long nobody touched the Mac before")
  func looksSoonAfterAKey() async throws {
    let bench = try FocusBench()
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntilDimmed([bench.second, bench.third])
    try await Task.sleep(for: .milliseconds(300))
    let before = bench.desktop.dimsAsked

    bench.desktop.typeKey()

    // At one look a second there would be three at most by the time this gives up.
    try await bench.waitUntil { bench.desktop.dimsAsked - before >= 5 }
  }

  @Test("dims nothing once that window leaves the screen, until another has the focus")
  func letsGoOfAGoneWindow() async throws {
    let bench = try FocusBench()
    bench.arranger.focusMode.isOn = true
    try await bench.waitUntilDimmed([bench.second, bench.third])

    bench.desktop.hide(bench.first)

    try await bench.waitUntil { bench.desktop.dimStrength == nil }
    bench.desktop.click(bench.third)
    try await bench.waitUntilDimmed([bench.second])
  }
}

/// Three windows, the first in front and focused.
@MainActor
struct FocusBench {
  let first = WindowID(rawValue: 1)
  let second = WindowID(rawValue: 2)
  let third = WindowID(rawValue: 3)
  let desktop: SimulatedDesktop
  let arranger: Arranger

  init(access: SimulatedAccess = .allApps) throws {
    let area = try ScreenRect(x: 0, y: 0, width: 1500, height: 900)
    let windows = try [first, second, third].map { id in
      SimulatedWindow(
        id: id, app: AppID(rawValue: "com.example.editor"),
        frame: try ScreenRect(x: Double(id.rawValue) * 100, y: 100, width: 400, height: 300))
    }
    desktop = SimulatedDesktop(
      access: access,
      displays: [
        Display(id: DisplayID(rawValue: "main"), bounds: area, usableArea: area, currentSpace: nil)
      ],
      windows: windows, focusedWindow: first)
    arranger = Arranger(desktop: desktop, layout: .threeColumns)
  }

  func waitUntilDimmed(_ windows: Set<WindowID>) async throws {
    try await waitUntil { desktop.dimmedWindows == windows }
  }

  func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<600 where !condition() { try await Task.sleep(for: .milliseconds(5)) }
    try #require(condition())
  }
}
