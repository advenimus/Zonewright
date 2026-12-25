import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// Two displays with three columns, three layouts and no scene, so the rows are: displays, zones,
/// layouts, the new layout, actions and footer.
@Suite("Arrows in the menu bar panel")
@MainActor
struct PanelArrowTests {
  private let bench: SpaceBench
  private var arranger: Arranger { bench.arranger }
  private var zones: [ZoneID] { Layout.threeColumns.zones.map(\.id) }
  private var layouts: [LayoutID] { bench.library.layouts.map(\.id) }

  init() async throws {
    bench = try SpaceBench()
    try await bench.start()
  }

  private func open() async {
    arranger.openPanel(at: nil)
    await arranger.readPanelWindow()
  }

  /// What is reached after each arrow.
  private func press(_ arrows: Direction..., under banner: PanelBanner? = nil) -> [PanelSpot?] {
    arrows.map { arrow in
      #expect(arranger.pressInPanel(.arrow(arrow), under: banner) == nil)
      return arranger.panel?.spot
    }
  }

  @Test("the first arrow goes to the zone the window is in, or else to the first one")
  func startsAtTheWindow() async {
    await open()
    #expect(press(.down) == [.zone(zones[0])])

    _ = await arranger.perform(.moveToZone(2, nil))
    await open()
    #expect(press(.up) == [.zone(zones[1])])
  }

  @Test("they go over the zones as on the display, then to the rows below, and back to that zone")
  func walksDownAndUp() async throws {
    try #require(layouts.count == 3)
    await open()
    #expect(
      press(.right, .right, .right, .right)
        == [.zone(zones[0]), .zone(zones[1]), .zone(zones[2]), .zone(zones[2])])
    #expect(
      press(.down, .left, .down, .down, .right, .down, .right, .down)
        == [
          .layout(layouts[2]), .layout(layouts[1]), .newLayout, .action(.fillLayout),
          .action(.gatherWindows), .settings, .more, .more,
        ])
    #expect(
      press(.up, .up, .up, .up, .up, .up)
        == [
          .action(.focusMode), .newLayout, .layout(layouts[0]), .zone(zones[2]),
          .display(bench.main.id), .display(bench.main.id),
        ])
    #expect(press(.left, .down) == [.display(bench.left.id), .zone(zones[2])])
  }

  @Test("a banner is the first row, and scenes stand above the footer")
  func reachesBannerAndScenes() async throws {
    _ = await arranger.perform(.saveScene("Desk"))
    let scene = try #require(bench.library.scenes.first).id
    await open()
    _ = press(.up)
    #expect(
      press(.up, .up, .up, under: .tilingCompetes)
        == [.display(bench.main.id), .banner, .banner])
    arranger.pointInPanel(at: .editLayouts)
    #expect(press(.up, .up) == [.scene(scene), .action(.fillLayout)])
  }

  @Test("Return presses what they reached, and does nothing before that")
  func pressesWhatIsReached() async {
    await open()
    #expect(arranger.pressInPanel(.confirm, under: nil) == nil)
    #expect(arranger.panel != nil)
    _ = press(.right, .right)
    #expect(
      arranger.pressInPanel(.confirm, under: nil)
        == .run(.snap(bench.window, [zones[1]], bench.main.id), on: bench.window))
  }

  @Test("with a layout of no zones they begin at the first row there is")
  func startsWithoutZones() async throws {
    let empty = try Layout(name: "Empty", zones: [])
    try bench.library.add(empty)
    try bench.library.assign(empty.id, to: bench.main.id)
    await open()
    #expect(press(.down, .down) == [.display(bench.left.id), .layout(layouts[0])])
  }
}
