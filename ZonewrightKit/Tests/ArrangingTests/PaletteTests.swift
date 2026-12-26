import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Snap palette")
@MainActor
struct PaletteTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let other = WindowID(rawValue: 2)
  private let startFrame: ScreenRect
  private let main: Display
  private let left: Display
  private let desktop: SimulatedDesktop
  private let arranger: Arranger

  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
    left = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800), currentSpace: nil)
    desktop = SimulatedDesktop(
      displays: [main, left],
      windows: [
        SimulatedWindow(id: window, app: editor, frame: startFrame),
        SimulatedWindow(id: other, app: editor, frame: startFrame),
      ],
      focusedWindow: window)
    arranger = Arranger(desktop: desktop, layout: .threeColumns)
  }

  @Test("choosing 3 places the window that was focused into zone 3 of the pointer's display")
  func placesIntoTheChosenZone() async throws {
    desktop.movePointer(to: ScreenPoint(x: -600, y: 400))
    #expect(await arranger.perform(.showPalette) == .done)
    _ = await desktop.focus(other)

    let command = try #require(arranger.takeFromPalette(.zone(3)))
    #expect(arranger.palette == nil)
    #expect(await arranger.perform(command) == .done)

    let expected = try ScreenRect(x: -400, y: 0, width: 400, height: 800)
    #expect(await frame(of: window) == expected)
    #expect(await frame(of: other) == startFrame)
  }

  @Test("a zone shortcut while it is open places its window on the display it shows")
  func followsTheShortcutToThePaletteDisplay() async throws {
    desktop.movePointer(to: ScreenPoint(x: -600, y: 400))
    #expect(await arranger.perform(.showPalette) == .done)

    #expect(await arranger.perform(.moveToZone(9, nil)) == .nothingToDo(.noSuchZone))
    #expect(await arranger.perform(.moveToZone(Int.min, nil)) == .nothingToDo(.noSuchZone))
    #expect(arranger.palette != nil)
    #expect(await frame(of: window) == startFrame)

    #expect(await arranger.perform(.moveToZone(3, nil)) == .done)
    #expect(arranger.palette == nil)
    let expected = try ScreenRect(x: -400, y: 0, width: 400, height: 800)
    #expect(await frame(of: window) == expected)
  }

  /// The pointer starts at the top-left corner of the main display.
  private func open() async {
    #expect(await arranger.perform(.showPalette) == .done)
  }

  private func choose(_ choice: PaletteChoice? = nil) async throws -> ScreenRect? {
    let command = try #require(arranger.takeFromPalette(choice))
    #expect(await arranger.perform(command) == .done)
    return await frame(of: window)
  }

  @Test("the quick buttons place the window in a half or fill, with the gap and margin")
  func placesIntoAPart() async throws {
    arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    let expected: [(DisplayPart, ScreenRect)] = [
      (.half(.left), try ScreenRect(x: 20, y: 50, width: 725, height: 860)),
      (.half(.right), try ScreenRect(x: 755, y: 50, width: 725, height: 860)),
      (.half(.top), try ScreenRect(x: 20, y: 50, width: 1460, height: 425)),
      (.half(.bottom), try ScreenRect(x: 20, y: 485, width: 1460, height: 425)),
      (.fill, try ScreenRect(x: 20, y: 50, width: 1460, height: 860)),
    ]

    for (part, frame) in expected {
      // Twice, as a repeated choice must not cycle sizes as the shortcut does.
      for _ in 1...2 {
        await open()
        #expect(try await choose(.part(part)) == frame)
      }
    }
  }

  @Test("arrows move the highlight over the zones, and Return takes it")
  func movesTheHighlight() async throws {
    await open()
    #expect(arranger.palette?.highlight == .zone(1))

    for direction in [Direction.right, .right, .right, .left] {
      arranger.movePaletteHighlight(direction)
    }

    #expect(arranger.palette?.highlight == .zone(2))
    #expect(try await choose() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("down from the lowest zone reaches the quick buttons, and up goes back")
  func reachesTheParts() async throws {
    let layout = try Layout(
      name: "Rows",
      zones: [
        Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 0.5)),
        Zone(bounds: try FractionalRect(x: 0, y: 0.5, width: 1, height: 0.5)),
      ])
    let arranger = Arranger(desktop: desktop, layout: layout)
    _ = await arranger.perform(.showPalette)
    var seen: [PaletteChoice?] = []

    for direction in [Direction.down, .down, .down, .left, .right, .up] {
      arranger.movePaletteHighlight(direction)
      seen.append(arranger.palette?.highlight)
    }

    #expect(
      seen == [
        .zone(2), .part(.half(.left)), .part(.half(.left)), .part(.half(.left)),
        .part(.half(.right)), .zone(2),
      ])
    for _ in 1...9 {
      arranger.movePaletteHighlight(.down)
      arranger.movePaletteHighlight(.right)
    }
    #expect(arranger.palette?.highlight == .part(.fill))
  }

  @Test("arrows take zones that share a centre in number order before leaving them")
  func stepsThroughZonesWithOneCentre() async throws {
    let layout = try Layout(
      name: "Focus",
      zones: [
        Zone(bounds: try FractionalRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5)),
        Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1)),
      ])
    let arranger = Arranger(desktop: desktop, layout: layout)
    _ = await arranger.perform(.showPalette)
    var seen: [PaletteChoice?] = []

    let arrows: [Direction] = [.right, .right, .left, .left, .down, .down, .up, .up]
    for direction in arrows {
      arranger.movePaletteHighlight(direction)
      seen.append(arranger.palette?.highlight)
    }

    #expect(
      seen == [
        .zone(2), .zone(2), .zone(1), .zone(1), .zone(2), .part(.half(.left)), .zone(2), .zone(1),
      ])
  }

  @Test("a number with no zone does nothing and leaves the palette open", arguments: [0, 4, 9])
  func ignoresAMissingZone(number: Int) async {
    await open()

    #expect(arranger.takeFromPalette(.zone(number)) == nil)
    #expect(arranger.palette != nil)
  }

  @Test("closing it leaves the window where it is")
  func closes() async {
    await open()

    arranger.closePalette()

    #expect(arranger.palette == nil)
    #expect(arranger.takeFromPalette(.zone(1)) == nil)
    #expect(await frame(of: window) == startFrame)
  }

  @Test("another command closes it, and so does a new layout for the display")
  func closesOnChange() async throws {
    await open()
    _ = await arranger.perform(.moveToZone(2, nil))
    #expect(arranger.palette == nil)

    await open()
    try arranger.library.add(.halves)
    #expect(arranger.palette == nil)
  }

  @Test("a press in another app, another Space, or displays that change, close it")
  func closesOnDesktopChanges() async throws {
    let following = Task { await arranger.followDesktop() }
    defer { following.cancel() }
    try await settle { desktop.inputReaders == 1 && arranger.displays.count == 2 }

    await open()
    desktop.press(at: ScreenPoint(x: 1400, y: 900))
    try await settle { arranger.palette == nil }
    desktop.release(at: ScreenPoint(x: 1400, y: 900))

    await open()
    desktop.changeSpaces()
    try await settle { arranger.palette == nil }

    await open()
    desktop.connect([main])
    try await settle { arranger.palette == nil }

    await open()
    desktop.setAccess(.none)
    try await settle { arranger.palette == nil }
  }

  @Test("it sits around the pointer and stays inside the display")
  func staysInsideTheDisplay() async throws {
    desktop.movePointer(to: ScreenPoint(x: 700, y: 400))
    await open()
    let middle = arranger.palette?.panelFrame(width: 400, height: 300)
    #expect(try middle == ScreenRect(x: 500, y: 250, width: 400, height: 300))

    desktop.movePointer(to: ScreenPoint(x: 1490, y: 5))
    await open()
    let corner = arranger.palette?.panelFrame(width: 400, height: 300)
    #expect(try corner == ScreenRect(x: 1100, y: 30, width: 400, height: 300))
  }

  @Test("with no access, or no focused window, it does not open")
  func doesNotOpen() async {
    desktop.setAccess(.none)
    #expect(await arranger.perform(.showPalette) == .needsAccess([]))

    desktop.setAccess(.allApps)
    desktop.close(window)
    #expect(await arranger.perform(.showPalette) == .nothingToDo(.noFocusedWindow))
    #expect(arranger.palette == nil)
  }

  @Test("with a layout of no zones, Return takes the first quick button")
  func highlightsAPartWithoutZones() async throws {
    let arranger = Arranger(desktop: desktop, layout: try Layout(name: "Empty", zones: []))
    _ = await arranger.perform(.showPalette)
    #expect(arranger.palette?.highlight == .part(.half(.left)))

    let command = try #require(arranger.takeFromPalette())
    #expect(await arranger.perform(command) == .done)
    let leftHalf = try ScreenRect(x: 0, y: 30, width: 750, height: 900)
    #expect(await frame(of: window) == leftHalf)
  }

  @Test("with no pointer to be found, it shows the display of the window, in the middle")
  func fallsBackToTheWindowsDisplay() async throws {
    let away = WindowID(rawValue: 3)
    let frame = try ScreenRect(x: -900, y: 100, width: 400, height: 300)
    desktop.open([SimulatedWindow(id: away, app: editor, frame: frame)])
    _ = await desktop.focus(away)
    desktop.losePointer()

    #expect(await arranger.perform(.showPalette) == .done)

    #expect(arranger.palette?.display == left.id)
    let middle = arranger.palette?.panelFrame(width: 400, height: 300)
    #expect(try middle == ScreenRect(x: -800, y: 250, width: 400, height: 300))
  }

  private func settle(_ isDone: () -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(20)
    while !isDone(), .now < deadline { try await Task.sleep(for: .milliseconds(2)) }
    try #require(isDone())
  }

  private func frame(of window: WindowID) async -> ScreenRect? {
    await desktop.snapshot().windows.first { $0.id == window }?.frame
  }
}
