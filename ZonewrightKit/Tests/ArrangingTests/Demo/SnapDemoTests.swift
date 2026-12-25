import Arranging
import Testing

@Suite("The drag that the snapping settings play")
struct SnapDemoTests {
  private func steps(_ demo: SnapDemo, reducingMotion: Bool = false) -> [SnapDemo.Step] {
    demo.beats(reducingMotion: reducingMotion).map(\.step)
  }

  private func demo(_ change: (inout SnapDemo) -> Void) -> SnapDemo {
    var demo = SnapDemo()
    change(&demo)
    return demo
  }

  @Test("plays a drag to the landing once, and then rests where the window is about to be dropped")
  func playsADrag() {
    let beats = SnapDemo().beats(reducingMotion: false)

    #expect(beats.map(\.step) == [.loose, .holding, .over, .spanning, .dropped, .spanning])
    #expect(beats.dropLast().allSatisfy { $0.seconds > 0 })
    #expect(beats.last?.seconds == 0)
  }

  @Test("shows only where it rests while motion is reduced")
  func showsOnlyTheRest() {
    #expect(steps(SnapDemo(), reducingMotion: true) == [.spanning])
  }

  @Test("goes straight to where it rests for the highlight", arguments: [false, true])
  func showsTheHighlight(reducingMotion: Bool) {
    let demo = demo { $0.showHighlight() }

    #expect(steps(demo, reducingMotion: reducingMotion) == [.spanning])
  }

  @Test(
    "shows the landed windows while the room around them is changed, and then goes back",
    arguments: [false, true])
  func showsTheRoom(reducingMotion: Bool) {
    let changed = demo { $0.showRoom() }

    #expect(steps(changed, reducingMotion: reducingMotion) == [.dropped, .spanning])
    #expect((changed.beats(reducingMotion: reducingMotion).first?.seconds ?? 0) > 0)
  }

  @Test("keeps the landed windows as long as a slider for the room is held")
  func staysWhileHeld() {
    var demo = SnapDemo()
    demo.holdRoomSlider(true)
    #expect(steps(demo) == [.dropped])

    demo.showRoom()
    #expect(steps(demo) == [.dropped])

    demo.holdRoomSlider(false)
    #expect(steps(demo) == [.dropped, .spanning])
  }

  @Test("starts over for each change, also one like the change before")
  func startsOver() {
    var demo = demo { $0.showHighlight() }
    let before = demo

    demo.showHighlight()

    #expect(demo != before)
    demo.playDrag()
    #expect(steps(demo).first == .loose)
  }

  @Test("holds the snap key from the start of the drag to the drop, and the span key to cover two")
  func holdsKeys() {
    let steps = steps(SnapDemo())

    #expect(steps.map(\.holdsSnapKey) == [false, true, true, true, false, true])
    #expect(steps.map(\.holdsSpanKey) == [false, false, false, true, false, true])
  }

  @Test("lights the zones that the window would land in")
  func lightsTargets() {
    #expect(steps(SnapDemo()).map(\.targets) == [[], [], [1], [0, 1], [], [0, 1]])
  }

  @Test("drops the window over two zones after a drag, and into one for the room around it")
  func lands() {
    #expect(SnapDemo().landing == [0, 1])
    #expect(demo { $0.showHighlight() }.landing == [0, 1])
    #expect(demo { $0.showRoom() }.landing == [0])
  }
}
