import Testing
import ZoneModel

@Suite("The numbers that say where a zone is")
struct MeasureTests {
  private let rules = EditRules(grid: SnapGrid(columns: 4, rows: 4))

  private func set(
    _ layout: ZoneModel.Layout, _ measure: ZoneMeasure, to value: Double, in unit: MeasureUnit
  ) throws -> ZoneModel.Layout {
    layout.settingZone(
      layout.zones[0].id, measure, to: value, in: unit, on: try rect(0, 0, 2000, 1000),
      rules: rules)
  }

  @Test(
    "a zone's place and size read in percent of the display, or in its points",
    arguments: [
      (ZoneMeasure.left, 10.0, 200.0), (.top, 20, 200), (.width, 30, 600), (.height, 40, 400),
    ])
  func reads(measure: ZoneMeasure, percent: Double, points: Double) throws {
    let layout = try sample((0.1, 0.2, 0.3, 0.4))
    let area = try rect(0, 0, 2000, 1000)
    let id = layout.zones[0].id

    #expect(abs(layout.value(of: measure, ofZone: id, in: .percent, on: area) - percent) < 1e-9)
    #expect(layout.value(of: measure, ofZone: id, in: .points, on: area) == points)
    #expect(layout.value(of: measure, ofZone: ZoneID(), in: .percent, on: area) == 0)
  }

  @Test("a typed place keeps the size, a typed size keeps the place, and neither snaps")
  func sets() throws {
    let layout = try sample((0.1, 0.2, 0.3, 0.4))

    #expect(try frames(set(layout, .left, to: 33, in: .percent)) == [rect(330, 200, 300, 400)])
    #expect(try frames(set(layout, .top, to: 330, in: .points)) == [rect(100, 330, 300, 400)])
    #expect(try frames(set(layout, .width, to: 820, in: .points)) == [rect(100, 200, 410, 400)])
    #expect(try frames(set(layout, .height, to: 55, in: .percent)) == [rect(100, 200, 300, 550)])
  }

  @Test("a typed number stops at the display, and one that is no number changes nothing")
  func refuses() throws {
    let layout = try sample((0.1, 0.2, 0.3, 0.4))

    #expect(try frames(set(layout, .left, to: 90, in: .percent)) == [rect(700, 200, 300, 400)])
    #expect(try set(layout, .left, to: .nan, in: .percent) == layout)
  }

  @Test(
    "a field handing back the rounded number it shows leaves the zone where it is",
    // Halfway between two tenths, the field rounds to the even one, a hair over 0.05 away.
    arguments: [(0.1875, 18.8), (0.3125, 31.2), (0.0625, 6.2), (0.333, 33.3)] as [(Double, Double)])
  func ignoresItsOwnRounding(width: Double, shown: Double) throws {
    let layout = try sample((0, 0, width, 1))

    #expect(try set(layout, .width, to: shown, in: .percent) == layout)
  }

  @Test("a number typed a tenth from the one shown is taken")
  func takesASmallChange() throws {
    let layout = try sample((0, 0, 3.0 / 16, 1))

    #expect(try frames(set(layout, .width, to: 18.7, in: .percent)) == [rect(0, 0, 187, 1000)])
    #expect(try frames(set(layout, .width, to: 18.9, in: .percent)) == [rect(0, 0, 189, 1000)])
  }
}
