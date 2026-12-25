import Testing
import ZoneModel

@Suite("Undo and redo of each layout")
struct LayoutHistoriesTests {
  private struct SaveFailed: Error {}

  /// Stands in for the editor and what it has saved.
  private struct Editor {
    var saved: ZoneModel.Layout
    var histories = LayoutHistories()

    var zoneCount: Int { saved.zones.count }
    var canUndo: Bool { histories.canUndo(saved) }
    var canRedo: Bool { histories.canRedo(saved) }

    mutating func change(_ edit: (ZoneModel.Layout) -> ZoneModel.Layout) {
      histories.record(edit(saved), after: saved) { saved = $0 }
    }

    mutating func addZone() {
      change { $0.adding(Zone(bounds: $0.newZoneBounds())) }
    }

    /// An arrow key moving a zone a thousandth of the display to the right.
    mutating func nudge(_ index: Int = 0, isRepeat: Bool = false) {
      let id = saved.zones[index].id
      let moved = saved.movingZone(id, by: FractionalOffset(x: 0.001, y: 0), rules: EditRules())
      histories.record(moved, after: saved, holding: id, isRepeat: isRepeat) { saved = $0 }
    }

    mutating func undo() {
      histories.undo(saved) { saved = $0 }
    }

    mutating func redo() {
      histories.redo(saved) { saved = $0 }
    }
  }

  @Test("undo takes back one saved change at a time, and redo makes it again")
  func undoesAndRedoes() throws {
    var editor = Editor(saved: try sample((0, 0, 0.5, 1)))
    #expect(!editor.canUndo)

    editor.addZone()
    editor.addZone()
    editor.undo()

    #expect(editor.zoneCount == 2)
    #expect(editor.canUndo && editor.canRedo)
    editor.redo()
    #expect(editor.zoneCount == 3)
    #expect(!editor.canRedo)
  }

  @Test("each layout keeps its own changes")
  func keepsLayoutsApart() throws {
    var editor = Editor(saved: try sample((0, 0, 0.5, 1)))
    let other = try sample((0.5, 0, 0.5, 1))
    editor.addZone()

    #expect(!editor.histories.canUndo(other))
    #expect(editor.canUndo)
  }

  @Test("a layout's new name stays through undo and redo")
  func keepsTheName() throws {
    var editor = Editor(saved: try sample((0, 0, 0.5, 1)))
    editor.addZone()

    editor.saved = editor.saved.renamed("Desk")
    editor.undo()

    #expect(editor.saved.name == "Desk")
    #expect(editor.zoneCount == 1)
    editor.redo()
    #expect(editor.saved.name == "Desk")
  }

  @Test("zones changed elsewhere leave nothing to undo")
  func dropsAStaleHistory() throws {
    var editor = Editor(saved: try sample((0, 0, 0.5, 1)))
    editor.addZone()

    editor.saved = editor.saved.removingZone(editor.saved.zones[0].id)

    #expect(!editor.canUndo)
  }

  @Test("a change that could not be saved is not kept")
  func keepsOnlyWhatWasSaved() throws {
    var histories = LayoutHistories()
    let layout = try sample((0, 0, 0.5, 1))
    let added = layout.adding(Zone(bounds: layout.newZoneBounds()))

    #expect(throws: SaveFailed.self) {
      try histories.record(added, after: layout) { _ throws(SaveFailed) in throw SaveFailed() }
    }
    #expect(!histories.canUndo(added))
  }

  @Test("the nudges of a held key are one step, and each new press is another")
  func holdsAKey() throws {
    var editor = Editor(saved: try sample((0.1, 0, 0.2, 0.2), (0.5, 0.5, 0.2, 0.2)))
    editor.change { $0.removingZone($0.zones[1].id) }

    editor.nudge()
    for _ in 1...150 {
      editor.nudge(isRepeat: true)
    }
    editor.nudge()

    editor.undo()
    #expect(try frames(editor.saved) == [rect(251, 0, 200, 200)])
    editor.undo()
    #expect(try frames(editor.saved) == [rect(100, 0, 200, 200)])
    editor.undo()
    #expect(editor.zoneCount == 2)
  }

  @Test("a held key starts a new step after another change, after undo and on another zone")
  func endsARun() throws {
    let layout = try sample((0.1, 0, 0.2, 0.2), (0.5, 0.5, 0.2, 0.2))

    var changed = Editor(saved: layout)
    changed.nudge()
    changed.addZone()
    changed.nudge(isRepeat: true)
    changed.undo()
    #expect(changed.zoneCount == 3)
    #expect(try frames(changed.saved)[0] == rect(101, 0, 200, 200))

    var undone = Editor(saved: layout)
    undone.addZone()
    undone.nudge()
    undone.undo()
    undone.nudge(isRepeat: true)
    undone.undo()
    #expect(undone.zoneCount == 3)

    var moved = Editor(saved: layout)
    moved.nudge(0)
    moved.nudge(1, isRepeat: true)
    moved.undo()
    #expect(try frames(moved.saved) == [rect(101, 0, 200, 200), rect(500, 500, 200, 200)])
  }
}
