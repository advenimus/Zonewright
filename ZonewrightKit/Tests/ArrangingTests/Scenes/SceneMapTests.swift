import Arranging
import DesktopKit
import Library
import Testing
import ZoneModel

@Suite("A scene as a picture")
@MainActor
struct SceneMapTests {
  private let mail = AppID(rawValue: "com.example.mail")
  private let editor = AppID(rawValue: "com.example.editor")
  private let main: Display
  private let right: Display

  init() throws {
    main = try Self.display("main", x: 0, width: 1600)
    right = try Self.display("right", x: 1600, width: 1200)
  }

  private static func display(_ id: String, x: Double, width: Double) throws -> Display {
    let area = try ScreenRect(x: x, y: 0, width: width, height: 800)
    return Display(id: DisplayID(rawValue: id), bounds: area, usableArea: area, currentSpace: nil)
  }

  private func window(
    _ app: AppID, on display: Display, x: Double, width: Double
  ) throws -> SceneWindow {
    let relative = try FractionalRect(x: x, y: 0, width: width, height: 1)
    return SceneWindow(
      app: app, display: display.id, usableArea: display.usableArea, relative: relative,
      absolute: relative.frame(in: display.usableArea))
  }

  private func maps(of windows: [SceneWindow], on displays: [Display]) throws -> [SceneMap] {
    let library = makeLibrary(Layout.starting)
    let id = try library.addScene(named: "Work", windows: windows)
    let scene = try #require(library.scene(id))
    return SceneMap.maps(of: scene, on: displays)
  }

  @Test("has a zone for each place, with the apps that are there")
  func groupsByPlace() throws {
    let maps = try maps(
      of: [
        window(mail, on: main, x: 0, width: 0.5),
        window(editor, on: main, x: 0.5, width: 0.5),
        window(editor, on: main, x: 0.001, width: 0.5),
        window(editor, on: main, x: 0.002, width: 0.499),
      ], on: [main])

    let map = try #require(maps.first)
    #expect(map.zones.map(\.bounds.x) == [0, 0.5])
    #expect(map.zones.map { map.apps[$0.id] } == [[mail, editor], [editor]])
  }

  @Test("has a picture for each display it has windows on, left to right, then those not connected")
  func ordersTheDisplays() throws {
    let gone = try Self.display("gone", x: -1000, width: 1000)

    let maps = try maps(
      of: [
        window(mail, on: gone, x: 0, width: 1),
        window(mail, on: right, x: 0, width: 1),
        window(mail, on: main, x: 0, width: 1),
      ], on: [right, main])

    #expect(maps.map(\.id) == [main.id, right.id, gone.id])
    #expect(maps.map(\.isConnected) == [true, true, false])
    #expect(maps.map(\.shape) == [2, 1.5, 1.25])
  }

  @Test("is empty for a scene without windows")
  func emptyScene() throws {
    #expect(try maps(of: [], on: [main]).isEmpty)
  }
}
