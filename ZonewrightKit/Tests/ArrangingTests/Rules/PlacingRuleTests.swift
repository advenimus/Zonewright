import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The left display's usable area is 1200 by 800 points at (-1200, 0), the main one's 1500 by 900 at
/// (0, 30). Each has three columns.
@Suite("A rule that places an app's new windows")
@MainActor
struct PlacingRuleTests {
  @Test("puts a new window in its zone, from where Restore Last takes it back")
  func placesANewWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 3, on: $0.left) }

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, [-400, 0, 400, 800])
    bench.desktop.click(window)
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("stopping while a window settles leaves it where its app opened it")
  func stopsPlacingWhenTheWatchEnds() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let reads = bench.desktop.frameReads
    let window = try bench.openWindow(10)
    try await bench.waitUntil { bench.desktop.frameReads > reads }

    bench.stop()
    try await bench.waitUntil { bench.desktop.openingListeners == 0 }
    try await bench.waitForAnyPlacing()

    #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("a replacement rule only places windows that open after it starts")
  func ignoresOpeningsFromThePreviousWatch() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let earlier = try bench.openWindow(10)
    try bench.arranger.library.deleteRule(for: DragBench.browser)
    try bench.placeBrowser(in: 2, on: bench.main)
    let later = try bench.openWindow(11)

    try await bench.waitForFrame(of: later, [500, 30, 500, 900])
    #expect(await bench.frame(of: earlier) == (try ScreenRect(DragBench.openingPlace)))
    #expect(bench.desktop.placementsAsked.count == 1)
  }

  @Test("keeps the gap and margin")
  func keepsTheSpacing() async throws {
    let bench = try await DragBench.withNewWindows {
      $0.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
      try $0.placeBrowser(in: 1, on: $0.main)
    }

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, [20, 50, 480, 860])
  }

  @Test("falls back to the main display while its own is not connected")
  func fallsBackToTheMainDisplay() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 3, on: $0.left) }
    bench.desktop.connect([bench.main])

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, [1000, 30, 500, 900])
  }

  @Test("counts whichever layout the display uses")
  func placesInAZoneOfAnotherLayout() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.arranger.library.add(.halves)
      try bench.arranger.library.save(
        AppRule(
          app: DragBench.browser, action: .place(Layout.halves.zones[1].id, bench.main.id)))
    }

    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, [750, 30, 750, 900])
  }

  @Test("does nothing once its zone is gone, or for the windows of other apps")
  func needsItsZone() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 3, on: $0.left) }
    let other = try bench.openWindow(10, of: AppID(rawValue: "com.example.other"))
    let library = bench.arranger.library
    let layout = library.layouts[0]
    try library.update(layout.removingZone(bench.zones[2]))

    let window = try bench.openWindow(11)

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: other) == (try ScreenRect(DragBench.openingPlace)))
    #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("leaves dialogs, tabs and panels, and a window that comes back")
  func leavesWhatIsNotNew() async throws {
    let bench = try await DragBench.withNewWindows { bench in
      try bench.openWindow(10)
      bench.desktop.hide(WindowID(rawValue: 10))
      try bench.placeBrowser(in: 3, on: bench.left)
    }

    try bench.openWindow(11, role: .dialog)
    try bench.openWindow(12, role: .tab)
    try bench.openWindow(13, kind: .panel)
    bench.desktop.show(WindowID(rawValue: 10))

    try await bench.waitForAnyPlacing()
    for number: UInt32 in 10...13 {
      #expect(
        await bench.frame(of: WindowID(rawValue: number))
          == (try ScreenRect(DragBench.openingPlace)))
    }
  }

  @Test("does not place a window again that its app or the person moves away")
  func placesOnlyOnce() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let window = try bench.openWindow(10)
    try await bench.waitForFrame(of: window, [0, 30, 500, 900])

    bench.desktop.move(window, to: try ScreenRect([700, 100, 400, 400]))
    bench.desktop.activateApp()

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([700, 100, 400, 400])))
  }

  @Test("waits until the app has the window where it wants it")
  func waitsForTheApp() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }

    Self.moveAtEachLook(
      WindowID(rawValue: 10), on: bench.desktop,
      through: try (1...10).map { try ScreenRect([600 + Double($0) * 10, 500, 300, 200]) })
    let window = try bench.openWindow(10)

    try await bench.waitForFrame(of: window, [0, 30, 500, 900])
    bench.desktop.click(window)
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame(of: window) == (try ScreenRect([700, 500, 300, 200])))
  }

  private nonisolated static func moveAtEachLook(
    _ window: WindowID, on desktop: SimulatedDesktop, through frames: [ScreenRect]
  ) {
    guard let next = frames.first else { return }
    desktop.afterNextFrameRead {
      desktop.move(window, to: next)
      moveAtEachLook(window, on: desktop, through: Array(frames.dropFirst()))
    }
  }

  @Test("leaves a window that opens under the hand, as a tab that is dragged out does")
  func leavesAWindowInTheHand() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    try await bench.press(700, 600)

    let window = try bench.openWindow(10)
    try await bench.waitForAnyPlacing()
    try await bench.release(700, 600)

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("leaves a window that opens on a full-screen Space")
  func leavesAWindowInFullScreen() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 3, on: $0.left) }
    bench.showFullScreenSpace()

    let window = try bench.openWindow(10)

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("does nothing while its display shows a full-screen Space")
  func needsADisplayOutOfFullScreen() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 3, on: $0.main) }
    bench.showFullScreenSpace()

    let window = try bench.openWindow(10, at: [-900, 100, 300, 200])

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([-900, 100, 300, 200])))
  }

  @Test("leaves a window that the person drags before its turn comes")
  func leavesADraggedWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let letCommandsGoOn = try await bench.holdUpCommands()
    let window = try bench.openWindow(10)
    try await bench.waitForAnyPlacing()

    try await bench.press(700, 510)
    try await bench.drag(720, 530)
    await letCommandsGoOn()

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([620, 520, 300, 200])))
  }

  @Test("leaves a window that the person has dropped in a zone before its turn comes")
  func leavesADroppedWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    var placed: [Outcome] = []
    bench.arranger.onNewWindow = { placed.append($0) }
    let letCommandsGoOn = try await bench.holdUpCommands()
    let window = try bench.openWindow(10)
    try await bench.waitForAnyPlacing()

    try await bench.press(700, 510, holding: .shift)
    try await bench.drag(720, 530, holding: .shift)
    try await bench.release(720, 530, holding: .shift)
    await letCommandsGoOn()

    try await bench.waitForDrop()
    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([500, 30, 500, 900])))
    #expect(placed.isEmpty)
  }

  @Test("leaves a window that a command has placed meanwhile")
  func leavesAPlacedWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }

    let window = try bench.openWindow(10)
    #expect(
      await bench.arranger.perform(.snap(window, [bench.zones[1]], bench.main.id)) == .done)

    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([500, 30, 500, 900])))
  }

  @Test("leaves a window that an action link moves, though the link still hands the front back")
  func leavesAWindowMovedByALink() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    bench.arranger.runsLinkActions = true

    let window = try bench.openWindow(10)
    #expect(await bench.desktop.focus(window) == .focused)
    bench.desktop.activateOwnApp()
    bench.desktop.holdHandBack()
    let link = Task { await bench.arranger.follow("zonewright://run/move-to-zone?zone=2") }
    try await bench.waitForAnyPlacing()
    bench.desktop.letHandBack()

    #expect(await link.value == .ran(.done))
    try await bench.waitForAnyPlacing()
    #expect(await bench.frame(of: window) == (try ScreenRect([500, 30, 500, 900])))
  }

  @Test("places the one window an app opens as it starts, once no other comes")
  func placesTheFirstWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let splash = try bench.openWindow(10, asAppStarts: true)
    let window = try bench.openWindow(11, asAppStarts: true)
    bench.desktop.close(splash)

    try await bench.waitForFrame(of: window, [0, 30, 500, 900])
  }

  @Test("leaves the windows an app brings back as it starts")
  func leavesRestoredWindows() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }

    let first = try bench.openWindow(10, asAppStarts: true)
    try await Task.sleep(for: .milliseconds(300))
    let second = try bench.openWindow(11, asAppStarts: true)

    try await bench.waitUntilStarted()
    #expect(await bench.frame(of: first) == (try ScreenRect(DragBench.openingPlace)))
    #expect(await bench.frame(of: second) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("leaves them when they come slowly, even once the app no longer counts as starting")
  func leavesSlowlyRestoredWindows() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }

    let first = try bench.openWindow(10, asAppStarts: true)
    try await Task.sleep(for: .milliseconds(1300))
    let second = try bench.openWindow(11, asAppStarts: true)
    try await Task.sleep(for: .milliseconds(1300))
    let third = try bench.openWindow(12)

    try await bench.waitUntilStarted()
    for window in [first, second, third] {
      #expect(await bench.frame(of: window) == (try ScreenRect(DragBench.openingPlace)))
    }
  }

  @Test("does not stack a window that an app brings back late on the first")
  func leavesALateRestoredWindow() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let first = try bench.openWindow(10, asAppStarts: true)
    try await bench.waitForFrame(of: first, [0, 30, 500, 900])

    let late = try bench.openWindow(11, asAppStarts: true)

    try await bench.waitUntilStarted()
    #expect(await bench.frame(of: late) == (try ScreenRect(DragBench.openingPlace)))
  }

  @Test("places the one window of an app that starts again")
  func placesAfterARelaunch() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let first = try bench.openWindow(10, asAppStarts: true)
    try await bench.waitForFrame(of: first, [0, 30, 500, 900])
    bench.desktop.close(first)

    let second = try bench.openWindow(11, asAppStarts: true)

    try await bench.waitForFrame(of: second, [0, 30, 500, 900])
  }

  @Test("leaves the windows of an app that a scene is bringing back")
  func leavesWindowsOfAScene() async throws {
    let bench = try await DragBench.withNewWindows { try $0.placeBrowser(in: 1, on: $0.main) }
    let library = bench.arranger.library
    let place = try ScreenRect([900, 200, 400, 300])
    let scene = try library.addScene(
      named: "Work",
      windows: [
        SceneWindow(
          app: DragBench.browser, display: bench.main.id, usableArea: bench.main.usableArea,
          relative: try FractionalRect(of: place, in: bench.main.usableArea), absolute: place)
      ])
    try library.setOpensMissingApps(true, for: scene)
    let window = WindowID(rawValue: 10)
    bench.desktop.install(
      DragBench.browser,
      opening: [
        SimulatedWindow(
          id: window, app: DragBench.browser, frame: try ScreenRect(DragBench.openingPlace))
      ])

    let restoring = Task { await bench.arranger.perform(.restoreScene(scene)) }
    try await bench.waitForFrame(of: window, [900, 200, 400, 300])
    try await bench.waitUntilStarted()
    #expect(await bench.frame(of: window) == place)
    let passing = Task {
      while !Task.isCancelled {
        bench.clock.advance(by: .milliseconds(100))
        try? await Task.sleep(for: .milliseconds(1))
      }
    }
    #expect(await restoring.value == .done)
    passing.cancel()
  }

  @Test("asks for access to an app that runs without it, and not otherwise")
  func asksForAccess() async throws {
    let bench = try DragBench(access: .apps([]))
    try bench.openWindow(10)

    await bench.arranger.askForAccess(ifNeededBy: AppID(rawValue: "com.example.other"))
    #expect(bench.arranger.accessRequest == nil)

    await bench.arranger.askForAccess(ifNeededBy: DragBench.browser)
    #expect(bench.arranger.accessRequest == .app(DragBench.browser))
  }

  @Test("is what new windows are watched for, and only then")
  func watchesOnlyWhenNeeded() async throws {
    let bench = try DragBench()
    try bench.arranger.library.save(AppRule(app: bench.editor, action: .ignore))
    try await bench.start()
    #expect(bench.desktop.openingListeners == 0)

    try bench.placeBrowser(in: 1, on: bench.main)
    #expect(bench.desktop.openingListeners == 1)
    try bench.arranger.library.deleteRule(for: DragBench.browser)
    try await bench.waitUntil { bench.desktop.openingListeners == 0 }

    try bench.fillEmptyZones()
    #expect(bench.desktop.openingListeners == 1)
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.desktop.openingListeners == 0 }
  }
}
