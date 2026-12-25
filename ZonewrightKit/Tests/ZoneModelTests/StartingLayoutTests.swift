import Testing
import ZoneModel

@Suite("Starting layouts")
struct StartingLayoutTests {
  @Test("are three columns, halves, and a main zone with a sidebar, in that order")
  func areTheThreeExpected() throws {
    let area = try ScreenRect(x: 0, y: 0, width: 1200, height: 800)

    #expect(Layout.starting.map(\.name) == ["Three columns", "Halves", "Main and sidebar"])
    #expect(
      try Layout.starting.map { $0.zones.map { $0.frame(in: area) } } == [
        [
          ScreenRect(x: 0, y: 0, width: 400, height: 800),
          ScreenRect(x: 400, y: 0, width: 400, height: 800),
          ScreenRect(x: 800, y: 0, width: 400, height: 800),
        ],
        [
          ScreenRect(x: 0, y: 0, width: 600, height: 800),
          ScreenRect(x: 600, y: 0, width: 600, height: 800),
        ],
        [
          ScreenRect(x: 0, y: 0, width: 800, height: 800),
          ScreenRect(x: 800, y: 0, width: 400, height: 800),
        ],
      ])
  }

  @Test("have the same ids on every Mac, so that two Macs that sync do not get them twice")
  func keepTheirIds() {
    #expect(
      Layout.starting.map(\.id.rawValue.uuidString) == [
        "5A0E0000-0000-4000-8000-000000000100",
        "5A0E0000-0000-4000-8000-000000000200",
        "5A0E0000-0000-4000-8000-000000000300",
      ])
    #expect(
      Layout.starting.flatMap(\.zones).map(\.id.rawValue.uuidString) == [
        "5A0E0000-0000-4000-8000-000000000101",
        "5A0E0000-0000-4000-8000-000000000102",
        "5A0E0000-0000-4000-8000-000000000103",
        "5A0E0000-0000-4000-8000-000000000201",
        "5A0E0000-0000-4000-8000-000000000202",
        "5A0E0000-0000-4000-8000-000000000301",
        "5A0E0000-0000-4000-8000-000000000302",
      ])
  }
}
