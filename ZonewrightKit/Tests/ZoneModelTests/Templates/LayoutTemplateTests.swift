import Testing
import ZoneModel

@Suite("Templates")
struct LayoutTemplateTests {
  /// Left, top, width and height of each zone on a 1200 x 800 area. A third of 800 is 266.67, so the
  /// edges between three rows fall on 267 and 533.
  private static let expected: [(LayoutTemplate, [[Double]])] = [
    (.halves, [[0, 0, 600, 800], [600, 0, 600, 800]]),
    (.topAndBottom, [[0, 0, 1200, 400], [0, 400, 1200, 400]]),
    (.threeColumns, [[0, 0, 400, 800], [400, 0, 400, 800], [800, 0, 400, 800]]),
    (
      .fourColumns,
      [[0, 0, 300, 800], [300, 0, 300, 800], [600, 0, 300, 800], [900, 0, 300, 800]]
    ),
    (.threeRows, [[0, 0, 1200, 267], [0, 267, 1200, 266], [0, 533, 1200, 267]]),
    (.mainAndSidebar, [[0, 0, 840, 800], [840, 0, 360, 800]]),
    (.centered, [[0, 0, 300, 800], [300, 0, 600, 800], [900, 0, 300, 800]]),
    (.priority, [[0, 0, 800, 800], [800, 0, 400, 400], [800, 400, 400, 400]]),
    (
      .twoByTwo,
      [[0, 0, 600, 400], [600, 0, 600, 400], [0, 400, 600, 400], [600, 400, 600, 400]]
    ),
    (
      .threeByTwo,
      [
        [0, 0, 400, 400], [400, 0, 400, 400], [800, 0, 400, 400],
        [0, 400, 400, 400], [400, 400, 400, 400], [800, 400, 400, 400],
      ]
    ),
    (
      .threeByThree,
      [
        [0, 0, 400, 267], [400, 0, 400, 267], [800, 0, 400, 267],
        [0, 267, 400, 266], [400, 267, 400, 266], [800, 267, 400, 266],
        [0, 533, 400, 267], [400, 533, 400, 267], [800, 533, 400, 267],
      ]
    ),
  ]

  @Test("each gives its zones, in order", arguments: expected)
  func givesItsZones(template: LayoutTemplate, expected: [[Double]]) throws {
    let area = try ScreenRect(x: 0, y: 0, width: 1200, height: 800)

    let frames = template.zones().map { $0.frame(in: area) }

    #expect(
      try frames
        == expected.map { try ScreenRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) })
  }

  @Test("they are offered under plain names, in one order")
  func areNamed() {
    #expect(
      LayoutTemplate.allCases.map(\.name) == [
        "Halves", "Main and sidebar", "Centered", "Priority", "Three columns", "Four columns",
        "Top and bottom", "Three rows", "2 by 2 grid", "3 by 2 grid", "3 by 3 grid",
      ])
  }

  @Test("zones that touch share their edge exactly", arguments: LayoutTemplate.allCases)
  func sharesEdges(template: LayoutTemplate) {
    let zones = template.zones().map(\.bounds)
    let lefts = zones.map(\.x) + [1]
    let tops = zones.map(\.y) + [1]

    for zone in zones {
      #expect(lefts.contains(zone.x + zone.width))
      #expect(tops.contains(zone.y + zone.height))
    }
  }

  @Test("a blank layout is one zone that fills the display")
  func blankFillsTheDisplay() throws {
    let area = try ScreenRect(x: 0, y: 25, width: 1001, height: 703)

    #expect(Zone.blank().map { $0.frame(in: area) } == [area])
  }
}
