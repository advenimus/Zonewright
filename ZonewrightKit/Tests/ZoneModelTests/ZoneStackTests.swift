import Testing
import ZoneModel

@Suite("Zones drawn one over another")
struct ZoneStackTests {
  private let full: ScreenRect
  private let centred: ScreenRect

  init() throws {
    full = try ScreenRect([0, 0, 1000, 800])
    centred = try ScreenRect([250, 200, 500, 400])
  }

  @Test("the smallest lies on top, and of equal ones the one with the lowest number")
  func stacksTheSmallestOnTop() throws {
    #expect([centred, full].stackingOrder == [1, 0])
    let left = try ScreenRect([0, 0, 500, 800])
    let right = try ScreenRect([500, 0, 500, 800])
    #expect([left, full, right, centred].stackingOrder == [1, 2, 0, 3])
  }

  @Test("a zone with nothing over it is uncovered as a whole")
  func leavesAnUncoveredZoneWhole() throws {
    #expect([centred, full].uncoveredPart(at: 0, atLeast: 20) == centred)
    let tiny = try ScreenRect([0, 0, 10, 10])
    #expect([tiny].uncoveredPart(at: 0, atLeast: 20) == tiny)
  }

  @Test("the largest free part of a covered zone, the highest and then leftmost of equal ones")
  func findsTheLargestFreePart() throws {
    let expected = try ScreenRect([0, 0, 1000, 200])
    #expect([centred, full].uncoveredPart(at: 1, atLeast: 20) == expected)

    let leftHalf = try ScreenRect([0, 0, 500, 800])
    let rightHalfOfIt = try ScreenRect([500, 0, 500, 800])
    #expect([leftHalf, full].uncoveredPart(at: 1, atLeast: 20) == rightHalfOfIt)
  }

  @Test("a zone covered but for a sliver has no free part")
  func findsNoFreePart() throws {
    let left = try ScreenRect([0, 0, 500, 800])
    let right = try ScreenRect([510, 0, 490, 800])
    #expect([full, left, right].uncoveredPart(at: 0, atLeast: 20) == nil)
  }
}
