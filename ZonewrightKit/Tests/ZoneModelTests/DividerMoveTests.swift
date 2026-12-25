import Testing
import ZoneModel

@Suite("Drag a divider")
struct DividerMoveTests {
  private let left: ScreenRect
  private let right: ScreenRect
  private let divider: Divider<String>

  init() throws {
    left = try ScreenRect(x: 0, y: 30, width: 490, height: 900)
    right = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    divider = try #require(Divider.all(among: ["left": left, "right": right]).first)
  }

  @Test("the edges at the line move together and the others stay, so the gap stays the same")
  func movesTheEdgesAtTheLine() throws {
    #expect(
      try divider.frame(of: "left", movedBy: 60)
        == ScreenRect(x: 0, y: 30, width: 550, height: 900))
    #expect(
      try divider.frame(of: "right", movedBy: 60)
        == ScreenRect(x: 560, y: 30, width: 440, height: 900))
    #expect(divider.frame(of: "other", movedBy: 60) == nil)
  }

  @Test("a level line changes heights")
  func movesALevelLine() throws {
    let level = try #require(
      Divider.all(among: [
        "top": try ScreenRect(x: 0, y: 30, width: 500, height: 400),
        "bottom": try ScreenRect(x: 0, y: 430, width: 500, height: 500),
      ]).first)

    #expect(
      try level.frame(of: "top", movedBy: -100)
        == ScreenRect(x: 0, y: 30, width: 500, height: 300))
    #expect(
      try level.frame(of: "bottom", movedBy: -100)
        == ScreenRect(x: 0, y: 330, width: 500, height: 600))
  }

  @Test("it stops where a window on either side would get smaller than it can")
  func stopsAtTheSmallestLengths() {
    #expect(divider.travel(smallest: ["left": 300, "right": 420]) == -190...80)
  }

  @Test("windows whose smallest size is not known keep 50 points")
  func keepsUnknownWindowsUsable() {
    #expect(divider.travel(smallest: [:]) == -440...450)
  }

  @Test("a window that is already smaller than it is said to get does not move the line")
  func neverPushesTheLine() {
    #expect(divider.travel(smallest: ["left": 600, "right": 700]) == 0...0)
  }

  @Test("a window that grows stops, a gap away, at one that is not part of the line")
  func stopsAtOtherWindows() throws {
    let tall = try ScreenRect(x: 0, y: 30, width: 490, height: 900)
    let short = try ScreenRect(x: 500, y: 30, width: 500, height: 450)
    let farther = try ScreenRect(x: 600, y: 490, width: 400, height: 440)
    let uneven = try #require(Divider.all(among: ["tall": tall, "short": short]).first)

    #expect(uneven.travel(smallest: [:], beside: [farther]) == -440...100)
  }

  @Test("the other way it stops the same way")
  func stopsAtOtherWindowsTheOtherWay() throws {
    let short = try ScreenRect(x: 500, y: 30, width: 500, height: 450)
    let tall = try ScreenRect(x: 1000, y: 30, width: 500, height: 900)
    let farther = try ScreenRect(x: 0, y: 480, width: 800, height: 450)
    let uneven = try #require(Divider.all(among: ["short": short, "tall": tall]).first)

    #expect(uneven.travel(smallest: [:], beside: [farther]) == -200...450)
  }

  @Test("a window behind the ones at the line does not stop it")
  func ignoresWindowsBehind() throws {
    let behind = try ScreenRect(x: 750, y: 30, width: 750, height: 900)

    #expect(divider.travel(smallest: [:], beside: [behind]) == -440...450)
  }

  @Test("a frame a window took tells how far its edge at the line has come")
  func measuresHowFarAnEdgeCame() throws {
    let narrower = try ScreenRect(x: 0, y: 30, width: 460, height: 900)
    let shifted = try ScreenRect(x: 520, y: 30, width: 480, height: 900)

    #expect(divider.distance(reachedBy: narrower, for: "left") == -30)
    #expect(divider.distance(reachedBy: shifted, for: "right") == 20)
  }

  @Test("each window keeps the side away from the line")
  func namesTheSideToKeep() throws {
    let level = try #require(
      Divider.all(among: [
        "top": try ScreenRect(x: 0, y: 30, width: 500, height: 400),
        "bottom": try ScreenRect(x: 0, y: 430, width: 500, height: 500),
      ]).first)

    #expect(divider.keptEdge(of: "left") == .left)
    #expect(divider.keptEdge(of: "right") == .right)
    #expect(level.keptEdge(of: "top") == .top)
    #expect(level.keptEdge(of: "bottom") == .bottom)
  }

  @Test("a window faces only those it shares a stretch of the line with")
  func namesTheFacingWindows() throws {
    let uneven = try #require(
      Divider.all(among: [
        "tall": left,
        "top": try ScreenRect(x: 500, y: 30, width: 500, height: 300),
        "bottom": try ScreenRect(x: 500, y: 330, width: 500, height: 900),
        "low": try ScreenRect(x: 0, y: 930, width: 490, height: 300),
      ]).first { $0.axis == .vertical })

    #expect(uneven.facing("top") == ["tall"])
    #expect(uneven.facing("bottom") == ["tall", "low"])
    #expect(uneven.facing("tall") == ["top", "bottom"])
  }

  @Test("the handle moves along with the line")
  func movesTheHandle() throws {
    let handle = try ScreenRect(x: 490, y: 30, width: 10, height: 900)
    let level = try ScreenRect(x: 0, y: 425, width: 500, height: 10)

    #expect(
      try handle.moved(by: -30, across: .vertical)
        == ScreenRect(x: 460, y: 30, width: 10, height: 900))
    #expect(
      try level.moved(by: 25, across: .horizontal)
        == ScreenRect(x: 0, y: 450, width: 500, height: 10))
  }
}
