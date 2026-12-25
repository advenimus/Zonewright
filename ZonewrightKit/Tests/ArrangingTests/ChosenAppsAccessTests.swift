import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Access to chosen apps")
@MainActor
struct ChosenAppsAccessTests {
  private let allowed = AppID(rawValue: "com.example.allowed")
  private let editor = AppID(rawValue: "com.example.editor")
  private let browser = AppID(rawValue: "com.example.browser")
  private let editorWindow = WindowID(rawValue: 1)
  private let browserWindow = WindowID(rawValue: 2)
  private let namelessWindow = WindowID(rawValue: 3)
  private let startFrame: ScreenRect
  private let desktop: SimulatedDesktop
  private let clock = TestClock()
  private let arranger: Arranger

  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    desktop = SimulatedDesktop(
      access: .apps([allowed]),
      displays: [
        Display(
          id: DisplayID(rawValue: "main"),
          bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
          usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
      ],
      windows: [
        SimulatedWindow(id: editorWindow, app: editor, frame: startFrame),
        SimulatedWindow(id: browserWindow, app: browser, frame: startFrame),
        SimulatedWindow(id: namelessWindow, app: nil, frame: startFrame),
      ],
      focusedWindow: editorWindow)
    arranger = Arranger(desktop: desktop, layout: .threeColumns, now: { [clock] in clock.now })
  }

  @Test("acting on an app that is not allowed asks for that app and moves nothing")
  func asksForTheApp() async {
    let outcome = await arranger.perform(.moveToZone(2, nil))

    #expect(outcome == .needsAccess([editor]))
    #expect(arranger.accessRequest == .app(editor))
    #expect(await desktop.snapshot().windows.allSatisfy { $0.frame == startFrame })
  }

  @Test("the same app is asked for again only once 10 minutes have passed")
  func waitsBeforeAskingAgain() async {
    _ = await arranger.perform(.moveToZone(2, nil))
    arranger.dismissAccessRequest()
    #expect(arranger.accessRequest == nil)

    clock.advance(by: .seconds(599))
    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([editor]))
    #expect(arranger.accessRequest == nil)

    clock.advance(by: .seconds(1))
    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([editor]))
    #expect(arranger.accessRequest == .app(editor))
  }

  @Test("asking for one app does not delay asking for another")
  func countsEachAppByItself() async {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.click(browserWindow)

    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([browser]))
    #expect(arranger.accessRequest == .app(browser))
  }

  @Test("an app without a bundle identifier needs access to all apps, asked for once")
  func asksForAllAppsForNamelessApp() async {
    desktop.click(namelessWindow)

    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([]))
    #expect(arranger.accessRequest == .allApps)

    arranger.dismissAccessRequest()
    #expect(await arranger.perform(.moveToZone(2, nil)) == .needsAccess([]))
    #expect(arranger.accessRequest == nil)
  }

  @Test("the request ends by itself once that app is allowed, not when another one is")
  func endsOnceTheAppIsAllowed() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))

    desktop.setAccess(.apps([allowed, browser]))
    try await Task.sleep(for: .milliseconds(20))
    #expect(arranger.accessRequest == .app(editor))

    desktop.setAccess(.apps([allowed, browser, editor]))
    try await waitUntil { arranger.accessRequest == nil }
  }

  @Test("allowing an earlier app does not end the request for a later one")
  func keepsTheLatestRequest() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    desktop.click(browserWindow)
    _ = await arranger.perform(.moveToZone(2, nil))

    desktop.setAccess(.apps([allowed, editor]))
    try await Task.sleep(for: .milliseconds(20))

    #expect(arranger.accessRequest == .app(browser))
  }

  @Test("the request ends when all access is removed, because one app is then not enough")
  func endsWhenAccessIsRemoved() async throws {
    let following = Task { await arranger.followDesktop() }
    defer { following.cancel() }
    try await waitUntil { arranger.access == .chosenApps }
    _ = await arranger.perform(.moveToZone(2, nil))

    desktop.setAccess(.none)

    try await waitUntil { arranger.accessRequest == nil }
  }

  @Test("the request ends when the app quits, with or without a bundle identifier")
  func endsWhenTheAppQuits() async throws {
    for window in [editorWindow, namelessWindow] {
      desktop.click(window)
      _ = await arranger.perform(.moveToZone(2, nil))
      try #require(arranger.accessRequest != nil)

      desktop.quitApp(of: window)

      try await waitUntil { arranger.accessRequest == nil }
    }
  }

  @Test("nothing waits for access any more once the request is dismissed or replaced")
  func stopsWaiting() async throws {
    _ = await arranger.perform(.moveToZone(2, nil))
    try await waitUntil { desktop.accessWaits == 1 }
    desktop.click(browserWindow)
    _ = await arranger.perform(.moveToZone(2, nil))
    try await Task.sleep(for: .milliseconds(20))
    #expect(desktop.accessWaits == 1)

    arranger.dismissAccessRequest()

    try await waitUntil { desktop.accessWaits == 0 }
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(5)) }
    try #require(condition())
  }
}
