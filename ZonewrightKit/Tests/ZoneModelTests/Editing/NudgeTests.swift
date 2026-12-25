import Testing
import ZoneModel

@Suite("Nudging a zone with the arrow keys")
struct NudgeTests {
  /// Grid and reach that would pull a nudge far off if they were followed.
  private let snapping = EditRules(
    grid: SnapGrid(columns: 4, rows: 4), reach: FractionalSize(width: 0.1, height: 0.1))

  private func nudged(
    _ toward: ZoneEdges, shift: Bool = false, command: Bool = false, option: Bool = false
  ) throws -> [ScreenRect] {
    let area = try ScreenRect(x: 0, y: 0, width: 1000, height: 500)
    let layout = try sample((0.1, 0.2, 0.3, 0.4))
    let nudge = Nudge(toward: toward, shift: shift, command: command, option: option)
    let after = layout.nudgingZone(layout.zones[0].id, nudge, in: area, rules: snapping)
    return try frames(after, 1000, 500)
  }

  @Test("an arrow moves 1 point, past grid lines and nearby edges")
  func onePoint() throws {
    #expect(try nudged(.left) == [rect(99, 100, 300, 200)])
    #expect(try nudged(.right) == [rect(101, 100, 300, 200)])
    #expect(try nudged(.top) == [rect(100, 99, 300, 200)])
    #expect(try nudged(.bottom) == [rect(100, 101, 300, 200)])
  }

  @Test("Shift moves 5 points and Command 10, and Command wins when both are held")
  func largerSteps() throws {
    #expect(try nudged(.right, shift: true) == [rect(105, 100, 300, 200)])
    #expect(try nudged(.bottom, command: true) == [rect(100, 110, 300, 200)])
    #expect(try nudged(.left, shift: true, command: true) == [rect(90, 100, 300, 200)])
  }

  @Test("Option moves only the right or bottom edge")
  func resizes() throws {
    #expect(try nudged(.right, option: true) == [rect(100, 100, 301, 200)])
    #expect(try nudged(.left, shift: true, option: true) == [rect(100, 100, 295, 200)])
    #expect(try nudged(.bottom, command: true, option: true) == [rect(100, 100, 300, 210)])
    #expect(try nudged(.top, option: true) == [rect(100, 100, 300, 199)])
  }

  @Test("a hundred nudges there and back end where they began")
  func addsUp() throws {
    let area = try ScreenRect(x: 0, y: 0, width: 3440, height: 1440)
    let layout = try sample((0.25, 0.25, 0.5, 0.5))
    var after = layout
    for direction in [ZoneEdges.left, .right, .top, .bottom] {
      let nudge = Nudge(toward: direction, shift: false, command: false, option: false)
      for _ in 1...100 {
        after = after.nudgingZone(layout.zones[0].id, nudge, in: area, rules: snapping)
      }
    }

    #expect(try frames(after, 3440, 1440) == frames(layout, 3440, 1440))
  }
}
