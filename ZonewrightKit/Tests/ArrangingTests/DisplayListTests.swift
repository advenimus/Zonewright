import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("The connected displays")
@MainActor
struct DisplayListTests {
  @Test("are known from the start and kept up with, even without access")
  func followsTheDisplays() async throws {
    let first = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: 0, y: 0, width: 1200, height: 800), currentSpace: nil)
    let second = Display(
      id: DisplayID(rawValue: "side"),
      bounds: try ScreenRect(x: 1200, y: 0, width: 900, height: 800),
      usableArea: try ScreenRect(x: 1200, y: 0, width: 900, height: 800), currentSpace: nil)
    let desktop = SimulatedDesktop(
      access: .none, displays: [first], windows: [], focusedWindow: nil)
    let arranger = Arranger(desktop: desktop, library: makeLibrary(Layout.starting))
    let following = Task { await arranger.followDesktop() }
    defer { following.cancel() }

    try await waitUntil { arranger.displays == [first] }
    desktop.connect([first, second])

    try await waitUntil { arranger.displays == [first, second] }
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<1000 where !condition() {
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(condition())
  }
}
