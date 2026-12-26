import Testing
import ZoneModel

@Suite("Which shortcut each action has")
struct ShortcutBoardTests {
  private let names = ["moveToZone1", "moveToZone2", "fill", "leftHalf"]
  private let one = KeyCombo(keyCode: 18, modifiers: [.control, .option])
  private let two = KeyCombo(keyCode: 19, modifiers: [.control, .option])
  private let f = KeyCombo(keyCode: 3, modifiers: [.control, .option])
  private let free = KeyCombo(keyCode: 0, modifiers: [.control, .shift])

  private func board(
    _ choices: [String: ShortcutChoice] = [:], set: DefaultShortcutSet = .controlOption,
    voiceOver: Bool = false
  ) -> ShortcutBoard {
    ShortcutBoard(names: names, choices: choices, defaults: set, isVoiceOverOn: voiceOver)
  }

  @Test("with no choice made, an action has its default, if it has one")
  func startsWithDefaults() {
    let board = board()

    #expect(board.state(of: "moveToZone1") == .on(one))
    #expect(board.state(of: "leftHalf") == .unset)
    #expect(board.registered == ["moveToZone1": one, "moveToZone2": two, "fill": f])
  }

  @Test("a choice takes the place of the default, also when it is none")
  func keepsChoices() {
    let board = board(["moveToZone1": .unbound, "leftHalf": .keys(free)])

    #expect(board.state(of: "moveToZone1") == .unset)
    #expect(board.state(of: "leftHalf") == .on(free))
  }

  @Test("a chosen shortcut wins over the same one as a default")
  func prefersChoices() {
    let board = board(["leftHalf": .keys(one)])

    #expect(board.state(of: "leftHalf") == .on(one))
    #expect(board.state(of: "moveToZone1") == .taken(one, by: "leftHalf"))
    #expect(board.registered["moveToZone1"] == nil)
  }

  @Test("of two choices of the same shortcut, the first in the list has it")
  func registersEachShortcutOnce() {
    let board = board(["leftHalf": .keys(free), "fill": .keys(free)])

    #expect(board.state(of: "fill") == .on(free))
    #expect(board.state(of: "leftHalf") == .taken(free, by: "fill"))
  }

  @Test("VoiceOver pauses the Control Option defaults, and nothing that was chosen")
  func pausesForVoiceOver() {
    let chosen = KeyCombo(keyCode: 0, modifiers: [.control, .option])

    let board = board(["leftHalf": .keys(chosen)], voiceOver: true)

    #expect(board.state(of: "moveToZone1") == .paused(one))
    #expect(board.state(of: "leftHalf") == .on(chosen))
    #expect(board.registered == ["leftHalf": chosen])
    #expect(board.hasPausedShortcuts)
  }

  @Test("VoiceOver pauses nothing once the other set is used")
  func keepsOtherSet() {
    let board = board(set: .controlCommand, voiceOver: true)

    #expect(
      board.state(of: "moveToZone1")
        == .on(KeyCombo(keyCode: 18, modifiers: [.control, .command])))
    #expect(!board.hasPausedShortcuts)
  }

  @Test("names the action that has a shortcut, paused or not")
  func findsTheOwner() {
    #expect(board().owner(of: one, besides: "fill") == "moveToZone1")
    #expect(board(voiceOver: true).owner(of: one, besides: "fill") == "moveToZone1")
    #expect(board().owner(of: one, besides: "moveToZone1") == nil)
    #expect(board().owner(of: free, besides: "fill") == nil)
  }

  @Test("giving an action the shortcut of another moves it")
  func moves() {
    let changes = board().changes(recording: one, for: "leftHalf")

    #expect(changes == ["leftHalf": .keys(one), "moveToZone1": .unbound])
  }

  @Test("moving also clears a choice that had lost the shortcut to another")
  func clearsEveryChoiceOfIt() {
    let board = board(["fill": .keys(free), "leftHalf": .keys(free)])

    let changes = board.changes(recording: free, for: "moveToZone2")

    #expect(changes == ["moveToZone2": .keys(free), "fill": .unbound, "leftHalf": .unbound])
  }

  @Test("going back to a default takes it from the action it was given to")
  func resets() {
    let board = board(["moveToZone1": .unbound, "leftHalf": .keys(one)])

    #expect(board.owner(ofDefaultFor: "moveToZone1") == "leftHalf")
    #expect(
      board.changes(resetting: "moveToZone1")
        == ["moveToZone1": ShortcutChoice?.none, "leftHalf": .unbound])
    #expect(board.changes(resetting: "leftHalf") == ["leftHalf": ShortcutChoice?.none])
  }

  @Test("resetting a default clears every choice that would take it")
  func clearsEveryChoiceOnReset() {
    let board = board(["moveToZone1": .unbound, "fill": .keys(one), "leftHalf": .keys(one)])

    #expect(
      board.changes(resetting: "moveToZone1")
        == ["moveToZone1": ShortcutChoice?.none, "fill": .unbound, "leftHalf": .unbound])
  }

  @Test("resetting an explicitly chosen default names a choice it would clear")
  func namesCompetingChoice() {
    let board = board(["moveToZone1": .keys(one), "leftHalf": .keys(one)])

    #expect(board.owner(ofDefaultFor: "moveToZone1") == "leftHalf")
  }

  @Test("going back to a default of the other set takes it from the action it was given to")
  func resetsInTheOtherSet() {
    let controlCommandOne = KeyCombo(keyCode: 18, modifiers: [.control, .command])
    let board = board(
      ["moveToZone1": .unbound, "leftHalf": .keys(controlCommandOne)], set: .controlCommand)

    #expect(board.owner(ofDefaultFor: "moveToZone1") == "leftHalf")
    #expect(
      board.changes(resetting: "moveToZone1")
        == ["moveToZone1": ShortcutChoice?.none, "leftHalf": .unbound])
  }
}
