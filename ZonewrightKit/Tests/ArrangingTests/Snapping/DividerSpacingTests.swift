import Arranging
import Testing
import ZoneModel

@Suite("Dividers with a gap and margin")
@MainActor
struct DividerSpacingTests {
  /// The widest gap there is. The columns are 447, 446 and 447 wide, 40 apart and 40 from the edges.
  private func bench() async throws -> DividerBench {
    let bench = try DividerBench()
    bench.arranger.snapSettings.spacing = Spacing(gap: 40, margin: 40)
    try await bench.snapAll()
    return bench
  }

  private let columns = [[40.0, 70, 447, 820], [527, 70, 446, 820], [1013, 70, 447, 820]]

  @Test("the handle is in the middle of the gap, and both windows keep the gap as it moves")
  func keepsTheGap() async throws {
    let bench = try await bench()
    #expect(try await bench.frames() == columns.map { try ScreenRect($0) })

    #expect(try await bench.rest(at: 507, 400).frame == ScreenRect([502, 70, 10, 820]))
    try await bench.dragDivider(from: 507, to: 607)

    #expect(
      try await bench.frames() == [
        ScreenRect([40, 70, 547, 820]), ScreenRect([627, 70, 346, 820]),
        ScreenRect([1013, 70, 447, 820]),
      ])
  }

  @Test("reset puts the windows back in their zones, with the gap and margin")
  func resetKeepsThem() async throws {
    let bench = try await bench()
    try await bench.dragDivider(from: 507, to: 607)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)

    #expect(try await bench.frames() == columns.map { try ScreenRect($0) })
  }
}
