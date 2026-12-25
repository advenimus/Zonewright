import Arranging
import Library
import Testing
import ZoneModel

@Suite("Whether there are display profiles to list")
@MainActor
struct StartingProfileTests {
  private let library = makeLibrary(Layout.starting)

  @Test("there are none while there is only the one Zonewright starts with, and no scene")
  func onlyTheStartingOne() {
    #expect(library.hasOnlyStartingProfile)
  }

  @Test("there are once the person adds a profile")
  func withAnAddedProfile() throws {
    try library.addProfile(named: "Desk", for: [], copyingLayoutsInUse: false)

    #expect(!library.hasOnlyStartingProfile)
  }

  @Test("there is one once a scene can be chosen for it")
  func withAScene() throws {
    try library.addScene(named: "Work", windows: [])

    #expect(!library.hasOnlyStartingProfile)
  }

  @Test("a lone profile of the person's own is listed")
  func loneOwnProfile() throws {
    try library.addProfile(named: "Desk", for: [], copyingLayoutsInUse: false)
    try library.deleteProfile(.default)

    #expect(!library.hasOnlyStartingProfile)
  }
}
