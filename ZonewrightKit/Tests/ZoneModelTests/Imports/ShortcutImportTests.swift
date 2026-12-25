import Testing
import ZoneModel

private typealias Change = ShortcutImport.Change

private func held(_ key: Int) -> KeyCombo {
  KeyCombo(keyCode: key, modifiers: [.control, .option])
}

/// Control Option with F is `fill`'s default, with C `center`'s, and with H `maximizeHeight`'s.
private let fKey = held(3)
private let cKey = held(8)
private let hKey = held(4)

private func board(
  _ choices: [String: ShortcutChoice] = [:], isVoiceOverOn: Bool = false
) -> ShortcutBoard {
  ShortcutBoard(
    names: ["leftHalf", "fill", "center", "maximizeHeight"], choices: choices,
    defaults: .controlOption, isVoiceOverOn: isVoiceOverOn)
}

@Suite("Importing shortcuts")
struct ShortcutImportTests {
  @Test("keys that no action has are a change and nothing else")
  func changes() {
    let plan = board().importing(["leftHalf": held(123), "fill": held(36)])

    #expect(
      plan.changes == [
        Change(name: "leftHalf", from: nil, to: held(123)),
        Change(name: "fill", from: fKey, to: held(36)),
      ])
    #expect(plan.clashes.isEmpty)
    #expect(plan.alreadySet == 0)
    #expect(plan.choices == ["leftHalf": .keys(held(123)), "fill": .keys(held(36))])
  }

  @Test("an action whose keys go to another loses them")
  func takesKeys() {
    let plan = board().importing(["leftHalf": cKey])

    #expect(plan.changes == [Change(name: "leftHalf", from: nil, to: cKey)])
    #expect(plan.clashes == [.loses(name: "center", keys: cKey, to: "leftHalf")])
    #expect(plan.choices == ["leftHalf": .keys(cKey), "center": .unbound])
  }

  @Test("two actions that trade keys both change, and neither loses")
  func trades() {
    let plan = board().importing(["fill": cKey, "center": fKey])

    #expect(
      plan.changes == [
        Change(name: "fill", from: fKey, to: cKey), Change(name: "center", from: cKey, to: fKey),
      ])
    #expect(plan.clashes.isEmpty)
    #expect(plan.choices == ["fill": .keys(cKey), "center": .keys(fKey)])
  }

  @Test("of two with the same keys in the file, the one listed first here gets them")
  func sharedKeys() {
    let plan = board().importing(["center": held(36), "fill": held(36)])

    #expect(plan.changes == [Change(name: "fill", from: fKey, to: held(36))])
    #expect(plan.clashes == [.shared(name: "center", keys: held(36), with: "fill")])
    #expect(plan.choices == ["fill": .keys(held(36))])
  }

  @Test("keys an action already has change nothing")
  func alreadySet() {
    let plan = board(["leftHalf": .keys(held(123))])
      .importing(["leftHalf": held(123), "fill": fKey, "unheardOf": held(1)])

    #expect(plan.changes.isEmpty)
    #expect(plan.clashes.isEmpty)
    #expect(plan.alreadySet == 2)
    #expect(plan.choices.isEmpty)
  }

  @Test("keys held back for VoiceOver count as set and stay held back")
  func paused() {
    let plan = board(isVoiceOverOn: true).importing(["fill": fKey])

    #expect(plan.changes.isEmpty)
    #expect(plan.alreadySet == 1)
  }

  @Test("a default that another had taken from comes back, and is told of")
  func freed() {
    let plan = board(["leftHalf": .keys(hKey)]).importing(["leftHalf": held(123)])

    #expect(
      plan.changes == [
        Change(name: "leftHalf", from: hKey, to: held(123)),
        Change(name: "maximizeHeight", from: nil, to: hKey),
      ])
  }
}
