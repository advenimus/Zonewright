import DesktopContract
import DesktopKit
import Foundation

struct ContractRun {
  private static let longestWaitForPerson = Duration.seconds(180)

  let asksForAccess: Bool

  /// Returns whether every check passed and none was skipped.
  func run() async throws -> Bool {
    let stage = try MacStage(desktop: MacDesktop.forContract())
    defer { stage.quit() }

    var access = try await stage.access()
    var failures = await run(needing: .denied, with: access, on: stage)
    if access == .denied, asksForAccess {
      explainAccess()
      SystemSettingsPage.accessibility.open()
      if try await waitForAccess(on: stage) { access = .granted }
    }
    failures += await run(needing: .granted, with: access, on: stage)

    if failures > 0 {
      print("RESULT failed: \(failures) checks did not pass.")
    } else if access == .denied {
      print("RESULT incomplete: the other checks need access.")
    } else {
      print("RESULT passed")
    }
    return failures == 0 && access == .granted
  }

  private func run(
    needing required: ContractCheck.RequiredAccess, with access: ContractCheck.RequiredAccess,
    on stage: MacStage
  ) async -> Int {
    var failures = 0
    for check in DesktopContract.checks where check.requiredAccess == required {
      guard access == required else {
        print("SKIP \(check.name) (needs access to be \(required))")
        continue
      }
      for matching in [WindowMatching.byIdentifier, .byOwnerAndFrame] {
        do {
          try await check.run(on: stage.with(MacDesktop.forContract(matching: matching)))
          print("PASS \(check.name), windows matched \(matching)")
        } catch {
          failures += 1
          print("FAIL \(check.name), windows matched \(matching): \(error)")
        }
      }
    }
    return failures
  }

  /// macOS shows no question of its own to an app like this one.
  private func explainAccess() {
    print(
      """
      System Settings opens now. To give the helper access:
        1. Click + and choose this app:
           \(Bundle.main.bundleURL.path(percentEncoded: false))
        2. Choose "Choose Apps", then pick Zonewright Fixture from the same folder.
           That is all the checks need. "Override System Protections" allows all apps instead.
           Before macOS 27.3, only turn the helper on in the list.
        3. Leave the Mac alone while the test windows move.
      Is the helper in the list already? Click the info button (i) next to it instead of +.
      Waiting up to 3 minutes.
      """)
  }

  private func waitForAccess(on stage: MacStage) async throws -> Bool {
    guard let window = try await stage.openWindows()[.normal] else {
      throw FixtureError.windowsNotShown
    }
    return await withTaskGroup { group in
      group.addTask { await stage.desktop.waitForAccess(toAppOf: window) }
      group.addTask {
        try? await Task.sleep(for: Self.longestWaitForPerson)
        return false
      }
      defer { group.cancelAll() }
      return await group.next() ?? false
    }
  }
}
