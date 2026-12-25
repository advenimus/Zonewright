import DesktopKit
import Testing

/// Times are in seconds after the app was launched.
@Suite("Whether an app is still starting as it opens a window")
struct AppStartTests {
  private let launch = ContinuousClock.now

  private func found(
    at seconds: Double, isLaunchKnown: Bool = true, isLaunching: Bool = false,
    hasWindows: Bool = false
  ) -> AppStart {
    AppStart(
      launchedAt: isLaunchKnown ? launch : nil, isLaunching: isLaunching, hasWindows: hasWindows,
      foundAt: launch + .seconds(seconds))
  }

  private func answers(_ start: AppStart, windowsAt times: [Double]) -> [Bool] {
    var start = start
    return times.map { start.isStarting(openingWindowAt: launch + .seconds($0)) }
  }

  @Test("it is until no window has come for two seconds")
  func lastsWhileWindowsCome() {
    #expect(
      answers(found(at: 0), windowsAt: [5, 6.5, 8, 9.9, 12, 12.5])
        == [true, true, true, true, false, false])
  }

  @Test("it is not when its first window comes after half a minute")
  func needsAnEarlyWindow() {
    #expect(answers(found(at: 0), windowsAt: [29, 30.5]) == [true, true])
    #expect(answers(found(at: 0), windowsAt: [31, 31.5]) == [false, false])
  }

  @Test("it is when it was launched before it was found, but has no window yet")
  func countsFromItsLaunch() {
    #expect(answers(found(at: 20), windowsAt: [21, 22]) == [true, true])
    #expect(answers(found(at: 300), windowsAt: [301, 302]) == [false, false])
  }

  @Test("it is not when it had its windows before it was found")
  func isOverOnceItHasWindows() {
    #expect(answers(found(at: 4, hasWindows: true), windowsAt: [5, 6]) == [false, false])
  }

  @Test("it is while more windows come to those it had when it was found launching")
  func goesOnFromTheWindowsFound() {
    #expect(
      answers(found(at: 4, isLaunching: true, hasWindows: true), windowsAt: [5, 6, 9])
        == [true, true, false])
  }

  @Test("without a time of launch, it is only when it was found launching")
  func needsALaunch() {
    #expect(answers(found(at: 4, isLaunchKnown: false), windowsAt: [5, 6]) == [false, false])
    #expect(
      answers(found(at: 4, isLaunchKnown: false, isLaunching: true), windowsAt: [5, 6])
        == [true, true])
  }
}
