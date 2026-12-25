import Arranging
import Testing

@Suite("The groups of the Shortcuts section")
struct ShortcutListTests {
  private let groups = [
    ShortcutList.Group(
      title: "Send to a zone",
      actions: [.init(id: "zone1", title: "Zone 1"), .init(id: "zone2", title: "Zone 2")]),
    ShortcutList.Group(
      title: "Halves and thirds",
      actions: [.init(id: "leftHalf", title: "Left half"), .init(id: "topHalf", title: "Top half")]),
  ]

  private func sections(
    _ list: ShortcutList, set: Set<String> = [], found: String? = nil,
    warned: Set<String> = [], refused: Set<String> = []
  ) -> [ShortcutList.Section] {
    list.sections(of: groups, set: set, found: found, warned: warned, refused: refused)
  }

  @Test("the first group is open and the others are closed")
  func startsWithTheFirstOpen() {
    #expect(sections(ShortcutList()).map(\.isOpen) == [true, false])
    #expect(sections(ShortcutList()).map(\.canClose) == [true, true])
  }

  @Test("a group opens and closes")
  func togglesGroups() {
    var list = ShortcutList()

    list.toggle(sections(list)[0])
    list.toggle(sections(list)[1])

    #expect(sections(list).map(\.isOpen) == [false, true])
  }

  @Test("each group counts how many of its actions have a shortcut")
  func countsWhatIsSet() {
    #expect(sections(ShortcutList(), set: ["zone1", "zone2"]).map(\.setCount) == [2, 0])
  }

  @Test("a search by action shows what matches, open, and leaves out the other groups")
  func searchesActions() {
    var list = ShortcutList()
    list.search = "top"

    let shown = sections(list, set: ["leftHalf"])

    #expect(shown.map(\.title) == ["Halves and thirds"])
    #expect(shown.map(\.actionIDs) == [["topHalf"]])
    #expect(shown.map(\.isOpen) == [true])
    #expect(shown.map(\.canClose) == [false])
    #expect(shown.map(\.setCount) == [1])
  }

  @Test("a search by group shows all its actions")
  func searchesGroups() {
    var list = ShortcutList()
    list.search = "thirds"

    #expect(sections(list).map(\.actionIDs) == [["leftHalf", "topHalf"]])
  }

  @Test("with a shortcut shows only those, in open groups")
  func showsOnlyWhatIsSet() {
    var list = ShortcutList()
    list.showsOnlySet = true

    let shown = sections(list, set: ["topHalf"])

    #expect(shown.map(\.actionIDs) == [["topHalf"]])
    #expect(shown.map(\.isOpen) == [true])
  }

  @Test("the group of the action a search of the settings led to is open from the start")
  func opensWhatWasFound() {
    #expect(sections(ShortcutList(), found: "topHalf").map(\.isOpen) == [true, true])
  }

  @Test("being led to an action clears the filters and keeps its group open")
  func revealsAnAction() {
    var list = ShortcutList()
    list.search = "zone"
    list.showsOnlySet = true
    list.toggle(sections(ShortcutList())[0])

    list.reveal("topHalf", in: groups)

    #expect(list.search == "")
    #expect(!list.showsOnlySet)
    #expect(sections(list)[1].isOpen)
  }

  @Test("being led to another row of the section keeps the filters")
  func keepsFiltersForOtherRows() {
    var list = ShortcutList()
    list.showsOnlySet = true

    list.reveal("showsOnlySet", in: groups)

    #expect(list.showsOnlySet)
  }

  @Test("each group counts its warnings, whatever the filters leave of it")
  func countsWarnings() {
    var list = ShortcutList()
    #expect(
      sections(list, warned: ["zone1", "leftHalf", "topHalf"]).map(\.warningCount) == [1, 2])

    list.search = "top"
    #expect(sections(list, warned: ["leftHalf", "topHalf"]).map(\.warningCount) == [2])
  }

  @Test("a group with a key that macOS refused starts open, and can be closed")
  func opensWhatWasRefused() {
    var list = ShortcutList()
    #expect(sections(list, warned: ["topHalf"]).map(\.isOpen) == [true, false])

    let shown = sections(list, warned: ["topHalf"], refused: ["topHalf"])
    #expect(shown.map(\.isOpen) == [true, true])

    list.toggle(shown[1])
    #expect(sections(list, refused: ["topHalf"]).map(\.isOpen) == [true, false])
  }
}
