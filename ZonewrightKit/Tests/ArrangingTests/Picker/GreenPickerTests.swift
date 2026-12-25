import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// The window is 800 by 600 at (100, 100) with its green button, 14 points square, at (147, 107).
@Suite("Green button picker")
@MainActor
struct GreenPickerTests {
  @Test("resting on the green button offers the zones of that display")
  func offersTheZones() async throws {
    let bench = try await DragBench.withPicker()

    bench.rest(on: bench.button)

    let picker = try await bench.picker()
    #expect(picker.window == bench.window)
    #expect(picker.display == bench.main.id)
    #expect(picker.zones.map(\.id) == bench.zones)
  }

  @Test("while it is shown, macOS does not open its own menu at that button")
  func holdsBackTheMenuOfMacOS() async throws {
    let bench = try await DragBench.withPicker()
    #expect(bench.desktop.menuHeldBack == nil)

    bench.rest(on: bench.button)
    _ = try await bench.picker()
    #expect(bench.desktop.menuHeldBack == (try bench.greenButton()))

    bench.rest(on: ScreenPoint(x: 700, y: 500))
    try await bench.waitUntil { bench.arranger.greenPicker == nil }
    #expect(bench.desktop.menuHeldBack == nil)
  }

  @Test("comes to a pointer that keeps moving about on the button, for which macOS does not wait")
  func offersToARestlessPointer() async throws {
    let bench = try await DragBench.withPicker()

    // Waiting for it to be still would take for as long as this goes on.
    for step in 0..<200 where bench.arranger.greenPicker == nil {
      bench.rest(on: ScreenPoint(x: step.isMultiple(of: 2) ? 149 : 159, y: 114))
      try await Task.sleep(for: .milliseconds(40))
    }

    #expect(bench.arranger.greenPicker != nil)
  }

  @Test("stays away once macOS has opened its own menu at that button")
  func leavesTheMenuOfMacOSAlone() async throws {
    let bench = try await DragBench.withPicker(menuDelay: .milliseconds(700))
    bench.desktop.beforeNextGreenButtonAnswer { try? await Task.sleep(for: .milliseconds(700)) }

    bench.rest(on: bench.button)
    try await bench.waitUntil { bench.desktop.isGreenButtonMenuShown }
    try await bench.waitForAnyPicker()

    #expect(bench.arranger.greenPicker == nil)
    #expect(bench.desktop.menuHeldBack == nil)
  }

  @Test("a click on a zone places that window there, in front, and closes the picker")
  func placesInAZone() async throws {
    let bench = try await DragBench.withPicker()
    let other = try bench.openSmallWindow()
    bench.desktop.click(other)
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    let outcome = await bench.arranger.pickFromGreenPicker(.zone(bench.zones[1]))

    #expect(outcome == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 500, y: 30, width: 500, height: 900)))
    #expect(await bench.desktop.focusedWindow() == bench.window)
    #expect(bench.arranger.greenPicker == nil)
  }

  @Test(
    "a click on a half or on fill places the window on that part of the display",
    arguments: [
      (DisplayPart.half(.left), 0.0, 30.0, 750.0, 900.0), (.half(.right), 750, 30, 750, 900),
      (.half(.top), 0, 30, 1500, 450), (.half(.bottom), 0, 480, 1500, 450),
      (.fill, 0, 30, 1500, 900),
    ])
  func placesInAPart(part: DisplayPart, x: Double, y: Double, width: Double, height: Double)
    async throws
  {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    let outcome = await bench.arranger.pickFromGreenPicker(.part(part))

    #expect(outcome == .done)
    #expect(await bench.frame() == (try ScreenRect(x: x, y: y, width: width, height: height)))
  }

  @Test("a zone and a half from the picker keep the gap and margin")
  func keepsTheSpacing() async throws {
    let bench = try await DragBench.withPicker()
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    #expect(await bench.arranger.pickFromGreenPicker(.zone(bench.zones[1])) == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 510, y: 50, width: 480, height: 860)))

    bench.rest(on: ScreenPoint(x: 564, y: 64))
    _ = try await bench.picker()
    #expect(await bench.arranger.pickFromGreenPicker(.part(.half(.left))) == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 20, y: 50, width: 725, height: 860)))
  }

  @Test("makes way for the snap palette, and stays away while that is open")
  func makesWayForThePalette() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    #expect(await bench.arranger.perform(.showPalette) == .done)
    #expect(bench.arranger.greenPicker == nil)

    bench.rest(on: ScreenPoint(x: 700, y: 500))
    bench.rest(on: bench.button)
    try await bench.waitForAnyPicker()
    #expect(bench.arranger.greenPicker == nil)
    #expect(bench.arranger.palette != nil)
  }

  @Test("opens just below the button, and is as tall as its picture of the display needs")
  func opensBelowTheButton() async throws {
    let bench = try await DragBench.withPicker()

    bench.rest(on: bench.button)

    let picker = try await bench.picker()
    #expect(picker.mapWidth == 212)
    #expect(picker.mapHeight == 127)
    #expect(picker.frame == (try ScreenRect(x: 133, y: 123, width: 232, height: 185)))
  }

  @Test("opens above the button when there is no room below, and stays on the display")
  func staysOnTheDisplay() async throws {
    let bench = try await DragBench.withPicker()
    bench.desktop.move(
      bench.window, to: try ScreenRect(x: 1400, y: 850, width: 800, height: 600))

    bench.rest(on: ScreenPoint(x: 1454, y: 864))

    let picker = try await bench.picker()
    #expect(picker.frame == (try ScreenRect(x: 1268, y: 670, width: 232, height: 185)))
  }

  @Test("on another display offers that display's zones, sized to its shape")
  func offersTheZonesOfTheOtherDisplay() async throws {
    let bench = try await DragBench.withPicker()
    bench.desktop.move(bench.window, to: try ScreenRect(x: -1100, y: 100, width: 600, height: 400))

    bench.rest(on: ScreenPoint(x: -1046, y: 114))

    let picker = try await bench.picker()
    #expect(picker.display == bench.left.id)
    #expect(picker.mapWidth == 210)
    #expect(picker.mapHeight == 140)
  }

  @Test("a plain click on the button reaches its app as always, and offers nothing")
  func passesOnAClick() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    try await bench.press(154, 114)
    try await bench.release(154, 114)

    #expect(bench.arranger.greenPicker == nil)
    #expect(bench.desktop.menuHeldBack == nil)
    #expect(
      bench.desktop.heardByApps == [
        .pointerDown(at: bench.button, holding: []), .pointerUp(at: bench.button, holding: []),
      ])
    #expect(bench.desktop.placementsAsked.isEmpty)
  }

  @Test("after a press on the button, offers again only once the pointer has left it")
  func staysAwayAfterAClick() async throws {
    let bench = try await DragBench.withPicker()
    try await bench.press(154, 114)
    try await bench.release(154, 114)

    bench.rest(on: ScreenPoint(x: 158, y: 114))
    try await bench.waitForAnyPicker()
    #expect(bench.arranger.greenPicker == nil)

    bench.rest(on: ScreenPoint(x: 700, y: 500))
    bench.rest(on: bench.button)
    _ = try await bench.picker()
  }

  @Test("stays while the pointer goes from the button into it, and closes when it moves away")
  func closesWhenThePointerMovesAway() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    for point in [ScreenPoint(x: 154, y: 122), ScreenPoint(x: 340, y: 300)] {
      bench.rest(on: point)
      try await bench.waitForAnyPicker()
      #expect(bench.arranger.greenPicker != nil)
    }
    bench.rest(on: ScreenPoint(x: 420, y: 300))

    try await bench.waitUntil { bench.arranger.greenPicker == nil }
  }

  @Test("closes when the pointer leaves it for a window of Zonewright, which no one else reports")
  func closesWhenThePointerLeavesIt() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    bench.arranger.leaveGreenPicker(at: ScreenPoint(x: 200, y: 200))
    #expect(bench.arranger.greenPicker != nil)
    bench.arranger.leaveGreenPicker(at: ScreenPoint(x: 500, y: 200))
    #expect(bench.arranger.greenPicker == nil)
  }

  @Test(
    "closes when its window moves, closes or goes off screen, or the displays or Spaces change",
    arguments: ["moves", "closes", "hides", "displays", "spaces"])
  func closesWhenWhatItWasForChanges(change: String) async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    switch change {
    case "moves":
      bench.desktop.move(bench.window, to: try ScreenRect(x: 0, y: 30, width: 800, height: 600))
    case "closes": bench.desktop.close(bench.window)
    case "hides": bench.desktop.hide(bench.window)
    case "displays": bench.desktop.connect([bench.main])
    default: bench.desktop.changeSpaces()
    }

    try await bench.waitUntil { bench.arranger.greenPicker == nil }
  }

  @Test("closes when the display's layout changes, as it shows the zones of the old one")
  func closesWhenTheLayoutChanges() async throws {
    let bench = try await DragBench.withPicker()
    try bench.arranger.library.add(Layout.halves)
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    #expect(await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id)) == .done)

    #expect(bench.arranger.greenPicker == nil)
  }

  @Test("closes when a window is grabbed to be dragged from anywhere")
  func makesWayForAGrab() async throws {
    let bench = try await DragBench.withPicker()
    bench.arranger.dragChord = .controlOption
    _ = try bench.openSmallWindow()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    // Another window than the picker's, so that only the grab itself can close it.
    try await bench.press(40, 60, holding: [.control, .option])
    try await bench.drag(60, 60, holding: [.control, .option])

    #expect(bench.arranger.greenPicker == nil)
    try await bench.release(60, 60)
  }

  @Test("a window that only takes another size than the zone's is brought to the front too")
  func bringsAnAdjustedWindowToTheFront() async throws {
    let bench = try await DragBench.withPicker(sizing: .atLeast(width: 700, height: 400))
    let other = try bench.openSmallWindow()
    bench.desktop.click(other)
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    let outcome = await bench.arranger.pickFromGreenPicker(.zone(bench.zones[1]))

    let taken = try ScreenRect(x: 500, y: 30, width: 700, height: 900)
    #expect(outcome == .adjusted([Placement(window: bench.window, frame: taken)]))
    #expect(await bench.desktop.focusedWindow() == bench.window)
  }

  @Test("does not ask an app for its button while the pointer is still moving")
  func asksOnlyOnceThePointerRests() async throws {
    let bench = try await DragBench.withPicker()

    for x in stride(from: 100.0, through: 300, by: 20) {
      bench.rest(on: ScreenPoint(x: x, y: 114))
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(bench.desktop.greenButtonQuestions == 0)
    try await bench.waitForAnyPicker()
    #expect(bench.desktop.greenButtonQuestions == 1)
  }

  @Test(
    "a pointer that creeps onto the button gets the picker",
    arguments: ["before it is asked about", "while the app answers", "after it was asked about"])
  func offersToAPointerThatCreepsOn(when: String) async throws {
    let bench = try await DragBench.withPicker()
    // The button begins at 147, and each step is too short to count as motion.
    let onTheButton = ScreenPoint(x: 147.5, y: 114)
    if when == "while the app answers" {
      bench.desktop.beforeNextGreenButtonAnswer {
        bench.desktop.movePointer(to: onTheButton)
        try? await Task.sleep(for: .milliseconds(50))
      }
    }

    bench.rest(on: ScreenPoint(x: 145, y: 114))
    if when == "before it is asked about" {
      try await Task.sleep(for: .milliseconds(30))
      bench.rest(on: onTheButton)
    } else if when == "after it was asked about" {
      try await bench.waitForAnyPicker()
      #expect(bench.arranger.greenPicker == nil)
      bench.rest(on: onTheButton)
    }

    _ = try await bench.picker()
  }

  @Test(
    "offers nothing when the pointer has moved on before the app answers",
    arguments: [ScreenPoint(x: 700, y: 500), ScreenPoint(x: 136, y: 114)])
  func dropsALateAnswer(end: ScreenPoint) async throws {
    let bench = try await DragBench.withPicker()
    bench.desktop.beforeNextGreenButtonAnswer {
      bench.desktop.movePointer(to: end)
      try? await Task.sleep(for: .milliseconds(50))
    }

    bench.rest(on: ScreenPoint(x: 148, y: 114))
    try await bench.waitUntil { bench.desktop.greenButtonQuestions >= 1 }
    try await bench.waitForAnyPicker()

    #expect(bench.arranger.greenPicker == nil)
  }

  @Test("offers nothing when the pointer has gone on to a window of Zonewright")
  func offersNothingFromOwnWindow() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    try await Task.sleep(for: .milliseconds(30))

    bench.desktop.movePointerOntoOwnWindow(at: ScreenPoint(x: 700, y: 500))
    try await bench.waitForAnyPicker()

    #expect(bench.arranger.greenPicker == nil)
  }

  @Test("offers nothing for a window in full screen")
  func offersNothingInFullScreen() async throws {
    let bench = try await DragBench.withPicker()
    bench.desktop.open([
      SimulatedWindow(
        id: bench.window, app: bench.editor, frame: bench.startFrame, isFullScreen: true)
    ])

    bench.rest(on: bench.button)
    try await bench.waitForAnyPicker()

    #expect(bench.arranger.greenPicker == nil)
  }

  @Test("offers nothing for an app Zonewright may not control, and asks for no access")
  func offersNothingWithoutAccess() async throws {
    let bench = try await DragBench.withPicker(
      access: .apps([AppID(rawValue: "com.example.other")]))

    bench.rest(on: bench.button)
    try await bench.waitForAnyPicker()

    #expect(bench.arranger.greenPicker == nil)
    #expect(bench.arranger.accessRequest == nil)
  }

  @Test("turned off, it stops listening to the pointer and closes")
  func stopsWhenTurnedOff() async throws {
    let bench = try await DragBench.withPicker()
    bench.rest(on: bench.button)
    _ = try await bench.picker()

    bench.arranger.offersZonesOnGreenButton = false

    #expect(bench.arranger.greenPicker == nil)
    #expect(bench.desktop.menuHeldBack == nil)
    try await bench.waitUntil { bench.desktop.pointerReaders == 0 }
  }
}

extension DragBench {
  /// The middle of the window's green button.
  var button: ScreenPoint { ScreenPoint(x: 154, y: 114) }

  static func withPicker(
    access: SimulatedAccess = .allApps, sizing: SimulatedWindow.Sizing = .any,
    menuDelay: Duration = .seconds(60)
  ) async throws -> DragBench {
    let bench = try DragBench(access: access, sizing: sizing)
    bench.desktop.greenMenuDelay = menuDelay
    bench.arranger.offersZonesOnGreenButton = true
    try await bench.start()
    try await bench.waitUntil { bench.desktop.pointerReaders == 1 }
    return bench
  }

  /// Of the window, 14 points square.
  func greenButton() throws -> GreenButton {
    GreenButton(window: window, frame: try ScreenRect(x: 147, y: 107, width: 14, height: 14))
  }

  func rest(on point: ScreenPoint) {
    desktop.movePointer(to: point)
  }

  /// Longer than the pointer has to rest, for tests in which nothing should change.
  func waitForAnyPicker() async throws {
    try await Task.sleep(for: .milliseconds(400))
  }

  func picker() async throws -> GreenPicker {
    try await waitUntil { self.arranger.greenPicker != nil }
    return try #require(arranger.greenPicker)
  }
}
