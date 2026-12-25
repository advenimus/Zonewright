import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Following access")
@MainActor
struct FollowAccessTests {
  private let window = WindowID(rawValue: 1)
  private let desktop: SimulatedDesktop
  private let arranger: Arranger

  init() throws {
    let area = try ScreenRect(x: 0, y: 30, width: 1500, height: 900)
    desktop = SimulatedDesktop(
      access: .none,
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), bounds: area, usableArea: area, currentSpace: nil)
      ],
      windows: [
        SimulatedWindow(id: window, app: AppID(rawValue: "com.example.editor"), frame: area)
      ],
      focusedWindow: window)
    arranger = Arranger(desktop: desktop, layout: .threeColumns)
  }

  @Test("access that is granted and removed while running is noticed without a restart")
  func noticesChanges() async throws {
    let following = Task { await arranger.followDesktop() }
    defer { following.cancel() }

    try await waitUntil { arranger.access == Access.none }

    desktop.setAccess(.allApps)
    try await waitUntil { arranger.access == .allApps }
    #expect(await arranger.perform(.moveToZone(1, nil)) == .done)

    desktop.setAccess(.none)
    try await waitUntil { arranger.access == Access.none }
    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([]))
  }

  @Test("access that changes right after it was first read is not missed")
  func noticesChangeAfterFirstRead() async throws {
    desktop.afterNextAccessRead { [desktop] in desktop.setAccess(.allApps) }
    let following = Task { await arranger.followDesktop() }
    defer { following.cancel() }

    try await waitUntil { arranger.access == .allApps }
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<1000 where !condition() { await Task.yield() }
    try #require(condition())
  }
}
