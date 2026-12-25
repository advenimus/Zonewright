import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The main display's usable area is 1500 by 900 points at (0, 30), in three columns of 500.
@Suite("A layout that fills its empty zones")
@MainActor
struct AutoFillTests {
  private static let zones = [[0.0, 30, 500, 900], [500, 30, 500, 900], [1000, 30, 500, 900]]

  @Test("gives each new window the first zone that no window is in, until none is left")
  func fillsEmptyZones() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.openWindow(9, at: Self.zones[1])
      try bench.fillEmptyZones()
    }

    let first = try bench.openWindow(10)
    let second = try bench.openWindow(11)
    try await bench.waitUntil {
      let frames = [await bench.frame(of: first), await bench.frame(of: second)]
      return Set(frames) == [try? ScreenRect(Self.zones[0]), try? ScreenRect(Self.zones[2])]
    }

    let third = try bench.openWindow(12)
    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: third) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("gives windows that open together a zone each, wherever they opened")
  func looksPastWindowsStillToBePlaced() async throws {
    let bench = try await DragBench.withNewWindows { try $0.fillEmptyZones() }

    let first = try bench.openWindow(10, at: [0, 30, 1500, 900])
    let second = try bench.openWindow(11, at: [0, 30, 1500, 900])

    try await bench.waitUntil {
      let frames = [await bench.frame(of: first), await bench.frame(of: second)]
      return Set(frames) == [try? ScreenRect(Self.zones[0]), try? ScreenRect(Self.zones[1])]
    }
  }

  @Test("looks past the window of a starting app that a rule will move, and no other of such apps")
  func looksPastTheWindowOfAStartingApp() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.fillEmptyZones()
      try bench.placeBrowser(in: 3, on: bench.main)
    }

    let ruled = try bench.openWindow(10, at: [0, 30, 1500, 900], asAppStarts: true)
    let restored = try bench.openWindow(
      11, of: AppID(rawValue: "com.example.other"), at: Self.zones[0], asAppStarts: true)
    let window = try bench.openWindow(12, of: bench.editor)

    try await bench.waitForFrame(of: window, Self.zones[1])
    try await bench.waitForFrame(of: ruled, Self.zones[2])
    #expect(await bench.frame(of: restored) == (try ScreenRect(Self.zones[0])))
  }

  @Test("counts the windows that an app brought back, which its rule leaves where they are")
  func countsRestoredWindows() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.fillEmptyZones()
      try bench.placeBrowser(in: 3, on: bench.main)
    }
    try bench.openWindow(10, at: Self.zones[0], asAppStarts: true)
    try bench.openWindow(11, at: Self.zones[0], asAppStarts: true)

    let window = try bench.openWindow(12, of: bench.editor)

    try await bench.waitForFrame(of: window, Self.zones[1])
  }

  @Test("does so only while it is in use where the window opens")
  func needsTheLayoutInUse() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.arranger.library.add(.halves)
      try bench.arranger.library.assign(Layout.halves.id, to: bench.main.id)
      try bench.fillEmptyZones()
    }

    let onMain = try bench.openWindow(10)
    let onLeft = try bench.openWindow(11, at: [-900, 100, 300, 200])

    try await bench.waitForFrame(of: onLeft, [-1200, 0, 400, 800])
    #expect(await bench.frame(of: onMain) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("leaves the apps a rule ignores, and lets a rule choose the zone")
  func followsTheRules() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.fillEmptyZones()
      try bench.arranger.library.save(AppRule(app: bench.editor, action: .ignore))
      try bench.placeBrowser(in: 3, on: bench.main)
    }

    let ignored = try bench.openWindow(10, of: bench.editor)
    let ruled = try bench.openWindow(11)

    try await bench.waitForFrame(of: ruled, Self.zones[2])
    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: ignored) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("helps out when the zone of a rule is gone")
  func helpsARuleWithoutItsZone() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      let library = bench.arranger.library
      try library.add(.halves)
      try bench.fillEmptyZones()
      try library.save(
        AppRule(
          app: DragBench.browser, action: .place(Layout.halves.zones[1].id, bench.main.id)))
      try library.delete(Layout.halves.id)
    }

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, Self.zones[0])
  }

  @Test("does not count the unseen windows of an app as in a zone")
  func looksPastUnseenWindows() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.openWindow(9, at: Self.zones[0], quirk: .unlisted)
      try bench.fillEmptyZones()
    }

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, Self.zones[0])
  }

  @Test("leaves a window that its app brings back into a zone as it starts")
  func leavesARestoredWindowInAZone() async throws {
    let bench = try await DragBench.withNewWindows { try $0.fillEmptyZones() }

    let window = try bench.openWindow(10, at: Self.zones[2], asAppStarts: true)
    let elsewhere = try bench.openWindow(
      11, of: AppID(rawValue: "com.example.other"), asAppStarts: true)

    try await bench.waitForFrame(of: elsewhere, Self.zones[0])
    #expect(await bench.frame(of: window) == (try ScreenRect(Self.zones[2])))
  }
}
