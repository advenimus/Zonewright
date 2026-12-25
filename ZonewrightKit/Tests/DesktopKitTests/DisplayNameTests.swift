import Testing
import ZoneModel

@testable import DesktopKit

@Suite("The names of displays")
struct DisplayNameTests {
  private func display(_ name: String, x: Double) throws -> Display {
    let area = try ScreenRect(x: x, y: 0, width: 1000, height: 800)
    return Display(
      id: DisplayID(rawValue: "at \(x)"), name: name, bounds: area, usableArea: area,
      currentSpace: SpaceID(rawValue: "one"), spaces: [Space(id: SpaceID(rawValue: "one"))])
  }

  @Test("those that macOS names keep their names, also when two have the same")
  func keepsNames() throws {
    let displays = [try display("Studio", x: 1000), try display("Studio", x: 0)]
    #expect(displays.namingTheNameless() == displays)
  }

  @Test("one without a name is called Display, and stays the same otherwise")
  func namesOne() throws {
    let displays = [try display("Studio", x: 0), try display("", x: 1000)]
    #expect(
      displays.namingTheNameless() == [displays[0], try display("Display", x: 1000)])
  }

  @Test("several without a name are numbered from the left, in the order they came in")
  func numbersSeveral() throws {
    let displays = [
      try display(" ", x: 2000), try display("Studio", x: 1000), try display("", x: 0),
    ]
    #expect(
      displays.namingTheNameless().map(\.name) == ["Display 2", "Studio", "Display 1"])
  }
}
