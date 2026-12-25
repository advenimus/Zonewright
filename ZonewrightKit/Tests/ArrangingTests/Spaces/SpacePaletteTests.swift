import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("The snap palette on a desktop with Spaces")
@MainActor
struct SpacePaletteTests {
  @Test("it offers the layout of the Space that shows, and closes when the Space changes")
  func followsTheSpace() async throws {
    let bench = try SpaceBench()
    defer { bench.stop() }
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    try await bench.start()

    #expect(await bench.arranger.perform(.showPalette) == .done)
    #expect(bench.arranger.palette?.layoutName == Layout.halves.name)

    try await bench.show(bench.code)
    #expect(bench.arranger.palette == nil)
  }

  @Test("it does not open over a full-screen window, and its choices do nothing there")
  func staysAwayFromFullScreen() async throws {
    let bench = try SpaceBench()
    defer { bench.stop() }
    try await bench.start()
    let before = await bench.frame()
    try await bench.show(bench.film)

    #expect(await bench.arranger.perform(.showPalette) == .nothingToDo(.fullScreenSpace))
    #expect(bench.arranger.palette == nil)
    #expect(
      await bench.arranger.perform(.snapToPart(bench.window, .fill, bench.main.id))
        == .nothingToDo(.fullScreenSpace))
    #expect(await bench.frame() == before)
  }

  @Test("it closes when another display profile brings other layouts")
  func closesOnAProfileSwitch() async throws {
    let bench = try SpaceBench()
    defer { bench.stop() }
    try await bench.start()
    let profile = try bench.library.addProfile(
      named: "Desk", for: [bench.main.id], copyingLayoutsInUse: false)
    try bench.library.assign(Layout.halves.id, to: bench.main.id)
    #expect(await bench.arranger.perform(.showPalette) == .done)

    #expect(await bench.arranger.perform(.activateProfile(profile)) == .done)

    #expect(bench.arranger.palette == nil)
  }
}
