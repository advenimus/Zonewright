import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The delay is the shortest there is, 0.2 s, unless a test says otherwise. The pointer starts on the main display.
@Suite("Hold to preview")
@MainActor
struct HoldPreviewTests {
  @Test(
    "holding the snap key alone shows the zones of the display under the pointer, after a delay")
  func showsTheZones() async throws {
    let bench = try await DragBench.holdingPreviews(delay: 1)
    bench.desktop.movePointer(to: ScreenPoint(x: -600, y: 400))

    bench.desktop.holdKeys(.shift)

    try await Task.sleep(for: .milliseconds(300))
    #expect(bench.shownDisplays.isEmpty)
    try await bench.waitUntil { bench.shownDisplays == [bench.left.id] }
    let overlay = bench.arranger.overlays.first { $0.isShown }
    #expect(
      overlay?.zones.first?.frame == (try ScreenRect(x: -1200, y: 0, width: 400, height: 800)))
    #expect(bench.targets.isEmpty)
  }

  @Test(
    "letting go, a key, a click or a further modifier hides them, and they stay away",
    arguments: Interruption.allCases)
  func hides(_ interruption: Interruption) async throws {
    let bench = try await DragBench.holdingPreviews()
    bench.desktop.holdKeys(.shift)
    try await bench.waitUntil { !bench.shownDisplays.isEmpty }

    interruption.happen(on: bench.desktop)

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test(
    "capitals typed at any speed never show them",
    arguments: [Duration.zero, .milliseconds(150)])
  func staysAwayWhileTyping(beforeTheLetter: Duration) async throws {
    let bench = try await DragBench.holdingPreviews()

    bench.desktop.holdKeys(.shift)
    try await Task.sleep(for: beforeTheLetter)
    bench.desktop.typeKey()

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a key typed just before the snap key was heard counts too")
  func countsAKeyFromJustBefore() async throws {
    let bench = try await DragBench.holdingPreviews()

    bench.desktop.typeKey()
    bench.desktop.holdKeys(.shift)

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test(
    "nothing shows for other keys, for a snap key held after another, or with a button down",
    arguments: [
      [ModifierKeys.control], [[.shift, .command]], [.command, [.command, .shift], .shift],
    ]
  )
  func needsTheSnapKeyAlone(_ held: [ModifierKeys]) async throws {
    let bench = try await DragBench.holdingPreviews()

    for keys in held { bench.desktop.holdKeys(keys) }

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("nothing shows when the snap key goes down while dragging, or stays down after it")
  func staysAwayAroundADrag() async throws {
    let bench = try await DragBench.holdingPreviews()
    try await bench.press(300, 500)

    try await bench.drag(320, 520, holding: .shift)
    try await bench.release(320, 520, holding: .shift)

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("nothing shows when the snap key of a drag is heard only after the drop")
  func staysAwayWhenTheKeyIsHeardLate() async throws {
    let bench = try await DragBench.holdingPreviews()
    try await bench.press(300, 500)
    try await Task.sleep(for: .milliseconds(300))

    bench.desktop.release(at: ScreenPoint(x: 320, y: 520))
    bench.desktop.holdKeys(.shift)

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("nothing shows either when it is heard long after the drop, but went down before it")
  func judgesTheKeyByWhenItWentDown() async throws {
    let bench = try await DragBench.holdingPreviews()
    try await bench.press(300, 500)
    try await Task.sleep(for: .milliseconds(300))
    let pressed = ContinuousClock.now
    try await bench.release(320, 520)
    try await Task.sleep(for: .milliseconds(300))

    bench.desktop.holdKeys(.shift, since: pressed)

    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("the delay counts from when the key went down")
  func countsTheDelayFromThePress() async throws {
    let bench = try await DragBench.holdingPreviews(delay: 1.5)
    let heard = ContinuousClock.now

    bench.desktop.holdKeys(.shift, since: heard - .milliseconds(1400))

    try await bench.waitUntil { !bench.shownDisplays.isEmpty }
    #expect(.now - heard < .milliseconds(1200))
  }

  @Test("the zones follow the pointer to another display")
  func followsThePointer() async throws {
    let bench = try await DragBench.holdingPreviews()
    bench.desktop.holdKeys(.shift)
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }

    bench.desktop.movePointer(to: ScreenPoint(x: -600, y: 400))

    try await bench.waitUntil { bench.shownDisplays == [bench.left.id] }
  }

  @Test("the snap key is the one chosen in the settings")
  func usesTheChosenKey() async throws {
    let bench = try await DragBench.holdingPreviews()
    bench.arranger.snapSettings.snapKey = .option

    bench.desktop.holdKeys(.shift)
    try await Task.sleep(for: Self.longEnough)
    #expect(bench.shownDisplays.isEmpty)

    bench.desktop.holdKeys([])
    bench.desktop.holdKeys(.option)
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }
  }

  @Test("off until it is turned on, and turning it off hides what shows")
  func followsTheSetting() async throws {
    let bench = try DragBench()
    try await bench.start()
    #expect(bench.desktop.keyReaders == 0)

    bench.arranger.holdPreview = HoldPreview(isOn: true, delay: 0.2)
    try await bench.waitUntil { bench.desktop.keyReaders == 1 }
    bench.desktop.holdKeys(.shift)
    try await bench.waitUntil { !bench.shownDisplays.isEmpty }
    bench.arranger.holdPreview.isOn = false

    #expect(bench.arranger.overlays.isEmpty)
    try await bench.waitUntil { bench.desktop.keyReaders == 0 }
  }

  @Test("losing access stops the keys being heard and hides what shows")
  func stopsWithoutAccess() async throws {
    let bench = try await DragBench.holdingPreviews()
    bench.desktop.holdKeys(.shift)
    try await bench.waitUntil { !bench.shownDisplays.isEmpty }

    bench.desktop.setAccess(.none)

    try await bench.waitUntil { bench.desktop.keyReaders == 0 }
    #expect(bench.arranger.overlays.isEmpty)
    bench.desktop.holdKeys([])
    bench.desktop.holdKeys(.shift)
    try await Task.sleep(for: Self.longEnough)
    #expect(bench.arranger.overlays.isEmpty)
  }

  private static let longEnough = Duration.milliseconds(450)
}

enum Interruption: CaseIterable, Sendable {
  case release, key, click, anotherModifier

  func happen(on desktop: SimulatedDesktop) {
    switch self {
    case .release: desktop.holdKeys([])
    case .key: desktop.typeKey()
    case .click: desktop.press(at: ScreenPoint(x: 1400, y: 800), holding: .shift)
    case .anotherModifier: desktop.holdKeys([.shift, .option])
    }
  }
}

extension DragBench {
  static func holdingPreviews(delay: Double = 0.2) async throws -> DragBench {
    let bench = try DragBench()
    bench.arranger.holdPreview = HoldPreview(isOn: true, delay: delay)
    try await bench.start()
    try await bench.waitUntil { bench.desktop.keyReaders == 1 }
    return bench
  }
}
