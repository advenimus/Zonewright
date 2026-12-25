import Testing
import ZoneModel

@Suite("Gap between windows and margin at the edges")
struct SpacedAreaTests {
  /// 1500 by 900 points at (0, 30).
  private func area(gap: Double, margin: Double) throws -> SpacedArea {
    SpacedArea(try ScreenRect([0, 30, 1500, 900]), spacing: Spacing(gap: gap, margin: margin))
  }

  private func columns(gap: Double, margin: Double) throws -> [ScreenRect] {
    let area = try area(gap: gap, margin: margin)
    return Layout.threeColumns.zones.map { area.frame(of: $0) }
  }

  @Test("equal zones stay equal, a gap apart and a margin from the edges")
  func keepsEqualZonesEqual() throws {
    // 1500 less two margins of 15 and two gaps of 30 leaves three times 470.
    #expect(
      try columns(gap: 30, margin: 15) == [
        ScreenRect([15, 45, 470, 870]), ScreenRect([515, 45, 470, 870]),
        ScreenRect([1015, 45, 470, 870]),
      ])
  }

  @Test("a gap works without a margin, and a margin without a gap")
  func worksWithOnlyOne() throws {
    #expect(
      try columns(gap: 30, margin: 0) == [
        ScreenRect([0, 30, 480, 900]), ScreenRect([510, 30, 480, 900]),
        ScreenRect([1020, 30, 480, 900]),
      ])
    #expect(
      try columns(gap: 0, margin: 30) == [
        ScreenRect([30, 60, 480, 840]), ScreenRect([510, 60, 480, 840]),
        ScreenRect([990, 60, 480, 840]),
      ])
  }

  @Test("an odd gap is whole points, and still that wide")
  func keepsAnOddGap() throws {
    let area = try area(gap: 5, margin: 0)

    #expect(try area.part(along: .left, share: 0.5) == ScreenRect([0, 30, 748, 900]))
    #expect(try area.part(along: .right, share: 0.5) == ScreenRect([753, 30, 747, 900]))
  }

  @Test("a part for the whole width and height keeps only the margin")
  func fillsUpToTheMargin() throws {
    #expect(try area(gap: 40, margin: 12).inner == ScreenRect([12, 42, 1476, 876]))
  }

  @Test("quarters keep the gap both ways")
  func quartersKeepTheGap() throws {
    let area = try area(gap: 10, margin: 20)

    #expect(try area.quarter(.topLeft) == ScreenRect([20, 50, 725, 425]))
    #expect(try area.quarter(.topRight) == ScreenRect([755, 50, 725, 425]))
    #expect(try area.quarter(.bottomLeft) == ScreenRect([20, 485, 725, 425]))
    #expect(try area.quarter(.bottomRight) == ScreenRect([755, 485, 725, 425]))
  }

  @Test("a zone thinner than the gap still has room for a window, inside it")
  func survivesThinZones() throws {
    let thin = Zone(bounds: try FractionalRect(x: 0.5, y: 0, width: 0.01, height: 1))

    #expect(
      try area(gap: 40, margin: 0).frame(of: thin).width == 1)
  }

  @Test("a window in zones is found with a gap and margin, and so are the zones beside it")
  func findsZones() throws {
    let area = ZonedArea(
      zones: Layout.threeColumns.zones, usableArea: try ScreenRect([0, 30, 1500, 900]),
      spacing: Spacing(gap: 40, margin: 40))
    // 1500 less two margins and two gaps of 40 leaves three times 446 and two thirds.
    let first = try ScreenRect([40, 70, 447, 820])
    let second = try ScreenRect([527, 70, 446, 820])
    let firstTwo = try ScreenRect([40, 70, 933, 820])

    #expect(area.step(.right, from: first) == second)
    #expect(area.expand(.right, from: first) == firstTwo)
    #expect(area.shrink(.left, from: firstTwo) == second)
    #expect(area.zones(making: firstTwo) == Layout.threeColumns.zones.prefix(2).map(\.id))
    #expect(area.areTogether(first, first))
    #expect(!area.areTogether(first, second))
  }

  @Test("a half on one display is a half on another, with the same gap and margin")
  func carriesHalves() throws {
    let spacing = Spacing(gap: 10, margin: 20)
    let from = ZonedArea(
      zones: [], usableArea: try ScreenRect([0, 30, 1500, 900]), spacing: spacing)
    let to = ZonedArea(
      zones: [], usableArea: try ScreenRect([1500, 0, 3000, 1800]), spacing: spacing)
    let half = try ScreenRect([755, 50, 725, 860])

    // Half of 3000 less two margins and a gap is 1475.
    #expect(
      try from.frame(for: half, foundBy: half, movingTo: to)
        == ScreenRect([3005, 20, 1475, 1760]))
  }
}
