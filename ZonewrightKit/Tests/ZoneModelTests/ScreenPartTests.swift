import Testing
import ZoneModel

@Suite("Parts of a display")
struct ScreenPartTests {
  @Test("thirds meet edge to edge in whole points when the display does not divide evenly")
  func thirdsShareEdges() throws {
    let area = try ScreenRect(x: -1000, y: 25, width: 1000, height: 700)

    let thirds = [area.part(.first), area.part(.center), area.part(.last)]

    #expect(
      thirds == [
        try ScreenRect(x: -1000, y: 25, width: 333, height: 700),
        try ScreenRect(x: -667, y: 25, width: 334, height: 700),
        try ScreenRect(x: -333, y: 25, width: 333, height: 700),
      ])
  }

  @Test(
    "parts from opposite sides that make up the whole share an edge",
    arguments: [1.0 / 2, 1.0 / 3, 2.0 / 3])
  func oppositeSidesShareEdges(share: Double) throws {
    let area = try ScreenRect(x: 0, y: 25, width: 1001, height: 701)

    let left = area.part(along: .left, share: share)
    let right = area.part(along: .right, share: 1 - share)
    let top = area.part(along: .top, share: share)
    let bottom = area.part(along: .bottom, share: 1 - share)

    #expect(right.x == left.x + left.width)
    #expect(left.width + right.width == 1001)
    #expect(bottom.y == top.y + top.height)
    #expect(top.height + bottom.height == 701)
    #expect(left.width == left.width.rounded())
    #expect(top.height == top.height.rounded())
  }
}
