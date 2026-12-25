import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import Testing
import ZoneModel

@Suite("The banner of the menu bar panel")
@MainActor
struct PanelBannerTests {
  private let bench: SpaceBench
  private let editor = AppID(rawValue: "com.example.editor")
  private var arranger: Arranger { bench.arranger }

  init() async throws {
    bench = try SpaceBench()
    try await bench.start()
  }

  private func banner(pausesShortcuts: Bool = false, update: String? = nil) -> PanelBanner? {
    arranger.panelBanner(pausesShortcuts: pausesShortcuts, waitingUpdate: update)
  }

  private func open() async {
    arranger.openPanel(at: nil)
    await arranger.readPanelWindow()
    await arranger.readPanelWindowAccess()
  }

  private func lookInto(_ banner: PanelBanner) async {
    await open()
    #expect(arranger.takeFromPanel(.banner, under: banner) == .fix(banner))
    #expect(arranger.panel == nil)
  }

  @Test("there is none while nothing is wrong")
  func saysNothing() async {
    await open()
    #expect(banner() == nil)
    #expect(arranger.takeFromPanel(.banner, under: nil) == nil)
  }

  @Test("the most urgent one shows, and one that was looked into makes way for the next")
  func showsTheMostUrgent() async throws {
    let layout = Layout.halves.id
    try bench.library.assign(layout, to: bench.left.id)
    try bench.library.assign(layout, to: bench.code, on: bench.main.id)
    try bench.library.delete(layout)
    bench.desktop.setTiling([.sideEdges])
    await arranger.readTiling()

    let expected: [PanelBanner] = [
      .lostLayout(bench.left.id), .lostSpaceLayout(bench.code, bench.main.id), .tilingCompetes,
      .shortcutsPaused, .updateWaiting("1.1"),
    ]
    for next in expected {
      #expect(banner(pausesShortcuts: true, update: "1.1") == next)
      await lookInto(next)
    }
    // Once all were looked into, the most urgent one is back.
    #expect(banner(pausesShortcuts: true, update: "1.1") == expected[0])
  }

  @Test("access that is off comes before everything, however often it was looked into")
  func putsAccessFirst() async throws {
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { arranger.access == Access.none }
    await lookInto(.accessOff)
    #expect(banner(pausesShortcuts: true, update: "1.1") == .accessOff)
  }

  @Test("with chosen apps it tells of the app in front only when that is not one of them")
  func tellsOfAnAppThatIsNotAllowed() async throws {
    bench.desktop.setAccess(.apps([AppID(rawValue: "com.example.mail")]))
    try await bench.waitUntil { arranger.access == .chosenApps }
    await open()
    #expect(banner() == .windowNotAllowed(editor))

    // A command for it asks by a notice, which the banner then speaks of.
    _ = await arranger.perform(.moveToZone(1, nil))
    #expect(banner() == .accessAsked(.app(editor)))
    arranger.dismissAccessRequest()

    bench.desktop.setAccess(.apps([editor]))
    await open()
    #expect(banner() == nil)
  }

  @Test("a damaged layouts file is told of")
  func tellsOfADamagedFile() async throws {
    let folder = newLibraryFolder()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("no layouts".utf8).write(to: folder.appending(path: "library.json"))
    let arranger = Arranger(desktop: bench.desktop, library: makeLibrary([.halves], in: folder))
    let notice = try #require(arranger.library.notices.first)
    #expect(
      arranger.panelBanner(pausesShortcuts: true, waitingUpdate: nil) == .libraryProblem(notice))
  }
}
