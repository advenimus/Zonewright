import Testing
import ZoneModel

@Suite("Divider")
struct DividerTests {
  private let left: ScreenRect
  private let right: ScreenRect

  init() throws {
    left = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    right = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
  }

  @Test("two windows side by side meet along one upright line")
  func findsAnUprightLine() {
    let dividers = Divider.all(among: ["left": left, "right": right])

    #expect(dividers.map(\.axis) == [.vertical])
    #expect(dividers.first?.before == ["left": left])
    #expect(dividers.first?.after == ["right": right])
  }

  @Test("a window above another meets it along one level line")
  func findsALevelLine() throws {
    let top = try ScreenRect(x: 0, y: 30, width: 500, height: 400)
    let bottom = try ScreenRect(x: 0, y: 440, width: 500, height: 490)

    let dividers = Divider.all(among: ["top": top, "bottom": bottom])

    #expect(dividers.map(\.axis) == [.horizontal])
    #expect(dividers.first?.before == ["top": top])
    #expect(dividers.first?.after == ["bottom": bottom])
  }

  @Test(
    "windows up to 40 points apart meet, and rounding may let them overlap by less than one",
    arguments: [
      (540.0, true), (541, false), (499.5, true), (499, false),
    ])
  func allowsForAGap(start: Double, meets: Bool) throws {
    let next = try ScreenRect(x: start, y: 30, width: 500, height: 900)

    #expect(Divider.all(among: ["left": left, "right": next]).count == (meets ? 1 : 0))
  }

  @Test("several windows on one side belong to the same line")
  func joinsStackedWindows() throws {
    let top = try ScreenRect(x: 500, y: 30, width: 500, height: 450)
    let bottom = try ScreenRect(x: 500, y: 480, width: 500, height: 450)

    let upright = Divider.all(among: ["left": left, "top": top, "bottom": bottom])
      .filter { $0.axis == .vertical }

    #expect(upright.map(\.before) == [["left": left]])
    #expect(upright.map(\.after) == [["top": top, "bottom": bottom]])
  }

  @Test("in a grid each pair has a line of its own, and windows that touch at a corner have none")
  func keepsPairsOfAGridApart() throws {
    // Rounding lets the rows overlap by half a point.
    let dividers = Divider.all(among: [
      1: try ScreenRect(x: 0, y: 0, width: 500, height: 450.5),
      2: try ScreenRect(x: 500, y: 0, width: 500, height: 450.5),
      3: try ScreenRect(x: 0, y: 450, width: 500, height: 450),
      4: try ScreenRect(x: 500, y: 450, width: 500, height: 450),
    ])

    let sides = dividers.map { [Set($0.before.keys), Set($0.after.keys)] }
    #expect(sides.count == 4)
    #expect(Set(sides) == [[[1], [2]], [[3], [4]], [[1], [3]], [[2], [4]]])
  }
}
