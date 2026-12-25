import Testing
import ZoneModel

@Suite("Undo and redo")
struct EditHistoryTests {
  @Test("undo goes back one change at a time, and redo forward again")
  func undoesAndRedoes() {
    var history = EditHistory("a")
    history.record("b")
    history.record("c")

    history.undo()
    #expect(history.present == "b")
    history.undo()
    history.undo()
    #expect(history.present == "a")
    #expect(!history.canUndo)
    history.redo()
    history.redo()
    history.redo()
    #expect(history.present == "c")
    #expect(!history.canRedo)
  }

  @Test("a new change after undo drops what could have been redone")
  func dropsRedo() {
    var history = EditHistory("a")
    history.record("b")
    history.undo()
    history.record("c")

    #expect(!history.canRedo)
    history.undo()
    #expect(history.present == "a")
  }

  @Test("recording what is already there adds no step and keeps what can be redone")
  func ignoresNoChange() {
    var history = EditHistory("a")
    history.record("b")
    history.undo()
    history.record("a")

    #expect(!history.canUndo)
    #expect(history.canRedo)
  }

  @Test("only the last hundred changes can be undone")
  func limits() {
    var history = EditHistory(0)
    for change in 1...150 {
      history.record(change)
    }
    var steps = 0
    while history.canUndo {
      history.undo()
      steps += 1
    }

    #expect(steps == 100)
    #expect(history.present == 50)
  }

  @Test("a change made to every step keeps them all")
  func maps() {
    var history = EditHistory(1)
    history.record(2)
    history.record(3)
    history.undo()

    var tens = history.map { $0 * 10 }

    #expect(tens.present == 20)
    tens.undo()
    #expect(tens.present == 10)
    tens.redo()
    tens.redo()
    #expect(tens.present == 30)
  }
}
