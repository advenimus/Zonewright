import Testing

@Suite("Moving a divider by a step, as VoiceOver does")
@MainActor
struct DividerStepTests {
  @Test("a step moves the line and the windows on both sides, and can be taken again")
  func moves() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 400)

    bench.arranger.stepDivider(by: 20)
    await bench.waitForRest()
    #expect(await bench.frames().map(\.width) == [520, 480, 500])
    #expect(await bench.frames().map(\.x) == [0, 520, 1000])

    try await bench.waitUntil { bench.arranger.dividerHandle != nil }
    bench.arranger.stepDivider(by: -40)
    await bench.waitForRest()
    #expect(await bench.frames().map(\.width) == [480, 520, 500])
  }

  @Test("a step with no handle shown moves nothing")
  func needsAHandle() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()

    bench.arranger.stepDivider(by: 20)
    await bench.waitForRest()

    #expect(await bench.frames().map(\.width) == [500, 500, 500])
  }
}
