import Arranging
import DesktopKit
import Library
import Testing
import ZoneModel

/// Three columns of 500 points without spacing. With a gap of 10 and a margin of 20 they are 480 wide.
@Suite("Gap and margin when a scene is restored")
@MainActor
struct SceneSpacingTests {
  private let wide = Spacing(gap: 10, margin: 20)

  /// A scene with the editor's window in the second zone.
  private func savedInZone(_ bench: SceneBench, _ spacing: Spacing) async throws -> SceneID {
    bench.arranger.snapSettings.spacing = spacing
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    let scene = try await bench.save()
    try bench.scatter()
    return scene
  }

  @Test("a window that was in a zone gets the gap and margin of now, and a free one its own place")
  func followsAChange() async throws {
    let bench = try SceneBench()
    let scene = try await savedInZone(bench, Spacing())
    bench.arranger.snapSettings.spacing = wide

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([510, 50, 480, 860])))
    #expect(await bench.frame(of: bench.mailWindow) == bench.mailPlace)
    #expect(await bench.arranger.perform(.step(.right)) == .done)
    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([1000, 50, 480, 860])))
  }

  @Test("a window that was in a zone goes back exactly while they are the same")
  func returnsExactly() async throws {
    let bench = try SceneBench()
    let scene = try await savedInZone(bench, wide)

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([510, 50, 480, 860])))
  }

  @Test("they are as wide on a display that got smaller")
  func keepsThemOnASmallerDisplay() async throws {
    let bench = try SceneBench()
    let scene = try await savedInZone(bench, wide)
    let small = try ScreenRect([0, 0, 750, 450])
    bench.desktop.connect([
      Display(id: bench.main.id, bounds: small, usableArea: small, currentSpace: nil)
    ])

    #expect(await bench.restore(scene) == .done)

    // Of the 710 points within the margin, two gaps of 10 leave 230 for each column.
    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([260, 20, 230, 410])))
  }

  @Test("a window left in its zone from before a change is saved where it is")
  func savesAnOlderPlace() async throws {
    let bench = try SceneBench()
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    bench.arranger.snapSettings.spacing = wide
    let scene = try await bench.save()
    try bench.scatter()

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([500, 30, 500, 900])))
  }
}
