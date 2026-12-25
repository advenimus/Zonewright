import Testing
import ZoneModel

@Suite("Dragging on the canvas")
struct ZoneDragTests {
  private let rules = EditRules()

  /// A drag on a canvas 1000 wide and high, whose points are thousandths of the display.
  private func drag(
    _ layout: ZoneModel.Layout, from start: (Double, Double), to locations: (Double, Double)...
  ) throws -> ZoneDrag {
    var drag = ZoneDrag(
      at: ScreenPoint(x: start.0, y: start.1), on: try rect(0, 0, 1000, 1000), of: layout,
      selected: nil)
    for location in locations {
      drag.move(to: ScreenPoint(x: location.0, y: location.1), rules: rules)
    }
    return drag
  }

  @Test("a drag from the middle of a zone moves it, and one from its edge resizes it")
  func movesAndResizes() throws {
    let layout = try sample((0.2, 0.2, 0.4, 0.4))

    let moved = try drag(layout, from: (400, 400), to: (500, 450))
    let resized = try drag(layout, from: (598, 400), to: (698, 450))

    #expect(moved.zone == layout.zones[0].id)
    #expect(try frames(moved.applied(to: layout)) == [rect(300, 250, 400, 400)])
    #expect(try frames(resized.applied(to: layout)) == [rect(200, 200, 500, 400)])
  }

  @Test("a pointer that moves under 3 points only clicks, but once moved it can come back")
  func slack() throws {
    let layout = try sample((0.2, 0.2, 0.4, 0.4))

    let clicked = try drag(layout, from: (400, 400), to: (402, 401))
    let returned = try drag(layout, from: (400, 400), to: (500, 400), (401, 400))

    #expect(clicked.applied(to: layout) == layout)
    #expect(try frames(returned.applied(to: layout)) == [rect(201, 200, 400, 400)])
  }

  @Test("an edge dragged within 7 points of another lands on it")
  func snaps() throws {
    let layout = try sample((0, 0, 0.2, 1), (0.5, 0, 0.5, 1))

    let near = try drag(layout, from: (198, 500), to: (492, 500))
    let far = try drag(layout, from: (198, 500), to: (490, 500))

    #expect(try frames(near.applied(to: layout))[0] == rect(0, 0, 500, 1000))
    #expect(try frames(far.applied(to: layout))[0] == rect(0, 0, 492, 1000))
  }

  @Test("a drag over empty space draws a zone with the last number")
  func draws() throws {
    let layout = try sample((0, 0, 0.25, 1))

    let pressed = try drag(layout, from: (400, 100))
    let drawn = try drag(layout, from: (400, 100), to: (600, 300))

    #expect(pressed.zone == nil)
    #expect(pressed.applied(to: layout) == layout)
    let after = drawn.applied(to: layout)
    #expect(try frames(after) == [rect(0, 0, 250, 1000), rect(400, 100, 200, 200)])
    #expect(after.zones.last?.id == drawn.zone)
    #expect(drawn.applied(to: after) == after)
  }

  @Test("a cancelled drag changes nothing, however far the pointer goes on")
  func cancels() throws {
    let layout = try sample((0.2, 0.2, 0.4, 0.4))
    var cancelled = try drag(layout, from: (400, 400), to: (500, 450))

    cancelled.cancel()
    cancelled.move(to: ScreenPoint(x: 600, y: 600), rules: rules)

    #expect(cancelled.isCancelled)
    #expect(cancelled.applied(to: layout) == layout)
  }

  @Test("names typed and zones added while a zone is dragged are kept on release")
  func keepsChangesMadeMeanwhile() throws {
    let layout = try sample((0, 0, 0.2, 0.2), (0.5, 0.5, 0.2, 0.2))
    let dragged = try drag(layout, from: (100, 100), to: (200, 100))
    let meanwhile = layout.renamingZone(layout.zones[0].id, to: "Mail")
      .renamed("Desk")
      .adding(Zone(bounds: try FractionalRect(x: 0.7, y: 0, width: 0.3, height: 0.3)))

    let released = dragged.applied(to: meanwhile)

    #expect(released.name == "Desk")
    #expect(released.zones.map(\.name) == ["Mail", nil, nil])
    #expect(
      try frames(released) == [
        rect(100, 0, 200, 200), rect(500, 500, 200, 200), rect(700, 0, 300, 300),
      ])
  }

  @Test("a zone deleted while it is dragged stays deleted")
  func keepsADeletion() throws {
    let layout = try sample((0, 0, 0.2, 0.2), (0.5, 0.5, 0.2, 0.2))
    let dragged = try drag(layout, from: (100, 100), to: (200, 100))
    let meanwhile = layout.removingZone(layout.zones[0].id)

    #expect(dragged.applied(to: meanwhile) == meanwhile)
  }

  @Test("a zone being drawn is not added to another layout that took the canvas")
  func leavesAnotherLayoutAlone() throws {
    let layout = try sample((0, 0, 0.25, 1))
    let drawn = try drag(layout, from: (400, 100), to: (600, 300))
    let other = try sample((0.5, 0, 0.5, 1))

    #expect(drawn.applied(to: other) == other)
  }
}
