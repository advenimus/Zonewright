import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("macOS window tiling that competes")
@MainActor
struct MacTilingTests {
  private func arranger(
    tiling: Set<TilingSwitch>, settings: SnapSettings = SnapSettings()
  ) async -> (Arranger, SimulatedDesktop) {
    let desktop = SimulatedDesktop(displays: [], windows: [], focusedWindow: nil)
    desktop.setTiling(tiling)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    arranger.snapSettings = settings
    await arranger.readTiling()
    return (arranger, desktop)
  }

  @Test("at the edges competes only while Zonewright snaps there too")
  func competesAtEdges() async {
    let (arranger, _) = await arranger(tiling: [.sideEdges, .topEdge])

    #expect(arranger.competingTiling == [.sideEdges, .topEdge])
    arranger.snapSettings.snapsAtEdges = false
    #expect(arranger.competingTiling.isEmpty)
  }

  @Test("with Option held competes only when Option is one of the two keys")
  func competesForOption() async {
    let (arranger, _) = await arranger(tiling: [.optionKey])

    #expect(arranger.competingTiling.isEmpty)
    arranger.snapSettings.snapKey = .option
    #expect(arranger.competingTiling == [.optionKey])
    arranger.snapSettings.snapKey = .shift
    arranger.snapSettings.spanKey = .option
    #expect(arranger.competingTiling == [.optionKey])
  }

  @Test("does not compete when its switches are off")
  func isQuietWhenOff() async {
    let (arranger, _) = await arranger(tiling: [])

    #expect(arranger.competingTiling.isEmpty)
  }

  @Test("is turned off at the person's word, and only what competes")
  func turnsOffWhatCompetes() async {
    let (arranger, desktop) = await arranger(tiling: Set(TilingSwitch.allCases))
    #expect(await desktop.tilingSwitchesOn() == Set(TilingSwitch.allCases))

    await arranger.turnOffCompetingTiling()

    #expect(!arranger.competingTilingStaysOn)
    #expect(arranger.competingTiling.isEmpty)
    #expect(await desktop.tilingSwitchesOn() == [.optionKey])
  }

  @Test("that cannot be turned off still counts")
  func tellsWhenItStaysOn() async {
    let (arranger, desktop) = await arranger(tiling: [.topEdge])
    desktop.lockTiling()

    await arranger.turnOffCompetingTiling()

    #expect(arranger.competingTilingStaysOn)
    #expect(arranger.competingTiling == [.topEdge])
  }

  @Test("is said to stay on only while every switch that competes has refused to go off")
  func forgetsARefusal() async {
    let (arranger, desktop) = await arranger(tiling: [.topEdge])
    #expect(!arranger.competingTilingStaysOn)
    desktop.lockTiling()
    await arranger.turnOffCompetingTiling()
    #expect(arranger.competingTilingStaysOn)

    // Another switch competes too, and has not been tried.
    desktop.setTiling([.topEdge, .optionKey])
    await arranger.readTiling()
    arranger.snapSettings.snapKey = .option
    #expect(!arranger.competingTilingStaysOn)
    arranger.snapSettings.snapKey = .shift
    #expect(arranger.competingTilingStaysOn)

    // Turned off in System Settings, and later on again.
    desktop.setTiling([])
    await arranger.readTiling()
    #expect(!arranger.competingTilingStaysOn)
    desktop.setTiling([.topEdge])
    await arranger.readTiling()
    #expect(!arranger.competingTilingStaysOn)
  }

  @Test("is read at the start, and again when the person comes back from another app")
  func isReadAgain() async throws {
    let bench = try DragBench()
    bench.desktop.setTiling([.topEdge])
    try await bench.start()
    try await bench.waitUntil { bench.arranger.competingTiling == [.topEdge] }

    bench.desktop.setTiling([])
    bench.desktop.activateApp()

    try await bench.waitUntil { bench.arranger.competingTiling.isEmpty }
  }
}
