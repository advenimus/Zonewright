import Testing
import ZoneModel

@Suite("Relative place")
struct RelativePlaceTests {
  private func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) throws
    -> ScreenRect
  {
    try ScreenRect(x: x, y: y, width: width, height: height)
  }

  @Test("of a window is the share of the usable area it covers, and leads to it on another area")
  func carriesToAnotherArea() throws {
    let relative = try FractionalRect(of: rect(150, 120, 600, 450), in: rect(0, 30, 1500, 900))

    #expect(relative == (try FractionalRect(x: 0.1, y: 0.1, width: 0.4, height: 0.5)))
    #expect(try relative.frame(in: rect(2000, 0, 1000, 600)) == rect(2100, 60, 400, 300))
  }

  @Test("of a window that sticks out is that of the window moved inside")
  func bringsAWindowInside() throws {
    let area = try rect(0, 0, 1000, 500)

    let past = try FractionalRect(of: rect(900, -40, 500, 100), in: area)
    let larger = try FractionalRect(of: rect(-10, 0, 2000, 900), in: area)

    #expect(past == (try FractionalRect(x: 0.5, y: 0, width: 0.5, height: 0.2)))
    #expect(larger == (try FractionalRect(x: 0, y: 0, width: 1, height: 1)))
  }
}
