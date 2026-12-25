import AppKit
import DesktopContract
import DesktopKit

/// Runs the checks that drag fixture windows with the real pointer.
struct DragRun {
  private static let zonewrights = [
    "io.github.advenimus.zonewright", "io.github.advenimus.zonewright.dev",
  ]

  private static var runningZonewrights: [NSRunningApplication] {
    zonewrights.flatMap(NSRunningApplication.runningApplications(withBundleIdentifier:))
  }

  /// Returns whether every check passed.
  func run() async throws -> Bool {
    guard Self.runningZonewrights.isEmpty else {
      print("RESULT refused: Zonewright is running and would react to the drags. Quit it first.")
      return false
    }
    let watch: PersonWatch
    do {
      watch = try PersonWatch()
    } catch {
      print("RESULT refused: \(error).")
      return false
    }

    let pointerAtStart = CGEvent(source: nil)?.location
    let stage = try MacStage(desktop: MacDesktop.forContract())
    defer { stage.quit() }
    guard try await stage.access() == .granted else {
      print("RESULT incomplete: these checks need access.")
      return false
    }

    var failures = 0
    for check in DesktopContract.dragChecks {
      do {
        try watch.requireNobody()
        try await check.run(on: stage)
        print("PASS \(check.name)")
      } catch let error as PersonError {
        await stage.letGoOfPointer()
        print("RESULT stopped: \(error).")
        return false
      } catch {
        failures += 1
        await stage.letGoOfPointer()
        print("FAIL \(check.name): \(error)")
      }
    }
    if let pointerAtStart { CGWarpMouseCursorPosition(pointerAtStart) }
    print(failures > 0 ? "RESULT failed: \(failures) checks did not pass." : "RESULT passed")
    return failures == 0
  }
}
