import Arranging
import Foundation
import Library
import Testing
import ZoneModel

@Suite("The picture of an action")
struct ActionPictureTests {
  private let third = 1.0 / 3

  @Test("a move to a zone shows that zone")
  func showsZones() {
    #expect(ActionPicture(.moveToZone(3, nil)) == .zone(3, nil))
    let display = DisplayID(rawValue: "left")
    #expect(ActionPicture(.moveToZone(2, display)) == .zone(2, display))
  }

  @Test("steps and swaps show their direction")
  func showsDirections() {
    #expect(ActionPicture(.step(.left)) == .step(.left))
    #expect(ActionPicture(.swap(.down)) == .swap(.down))
  }

  @Test("expanding shows where the window grows to from the middle")
  func showsExpanding() {
    #expect(
      ActionPicture(.expand(.left))
        == .place(
          CGRect(x: 0, y: 0, width: 2 * third, height: 1),
          from: CGRect(x: third, y: 0, width: third, height: 1)))
  }

  @Test("shrinking is the reverse of expanding from the same side")
  func showsShrinking() throws {
    guard case .place(let grown, let start?) = ActionPicture(.expand(.up)) else {
      Issue.record("Expanding should show a place and where the window was.")
      return
    }
    #expect(ActionPicture(.shrink(.up)) == .place(start, from: grown))
  }

  @Test("a fixed part shows that part")
  func showsParts() {
    #expect(
      ActionPicture(.position(.rightHalf))
        == .place(CGRect(x: 0.5, y: 0, width: 0.5, height: 1), from: nil))
  }

  @Test("a layout and a scene show themselves")
  func showsWhatThePersonMade() {
    let layout = LayoutID()
    let scene = SceneID()
    #expect(ActionPicture(.switchLayout(layout, nil)) == .layout(layout))
    #expect(ActionPicture(.restoreScene(scene)) == .scene(scene))
  }

  @Test("what has no place to show gets a symbol")
  func showsSymbols() {
    #expect(ActionPicture(.showPalette) == .symbol("square.grid.2x2"))
    #expect(ActionPicture(.toggleFocusMode) == .symbol("moon"))
    #expect(ActionPicture(.position(.restoreLast)) == .symbol("arrow.uturn.backward"))
  }
}
