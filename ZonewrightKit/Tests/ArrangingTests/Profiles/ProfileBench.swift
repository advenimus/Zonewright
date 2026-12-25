import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import Testing
import ZoneModel

/// An arranger following a desktop whose displays the test plugs in and out, and which says when
/// they have stopped changing.
@MainActor
final class ProfileBench {
  let laptop: Display
  let monitor: Display
  let side: Display
  let library: Library
  let desktop: SimulatedDesktop
  let arranger: Arranger
  private let settling = SettlingDisplays()
  private var following: Task<Void, Never>?

  /// Two benches over one folder are one Mac before and after the app is started again.
  init(folder: URL = newLibraryFolder()) throws {
    library = makeLibrary(Layout.starting, in: folder)
    laptop = try Self.display("laptop", x: 0)
    monitor = try Self.display("monitor", x: 1200)
    side = try Self.display("side", x: 2400)
    desktop = SimulatedDesktop(displays: [laptop], windows: [], focusedWindow: nil)
    let settling = settling
    arranger = Arranger(
      desktop: desktop, library: library, displaysSettle: { try await settling.wait() })
  }

  private static func display(_ id: String, x: Double) throws -> Display {
    let area = try ScreenRect(x: x, y: 0, width: 1200, height: 800)
    return Display(id: DisplayID(rawValue: id), bounds: area, usableArea: area, currentSpace: nil)
  }

  func add(_ name: String, for displays: [Display], empty: Bool = false) throws -> ProfileID {
    try library.addProfile(
      named: name, for: Set(displays.map(\.id)), copyingLayoutsInUse: !empty)
  }

  /// The same display at another size, as a new resolution gives.
  func resized(_ display: Display) throws -> Display {
    let area = try ScreenRect(
      x: display.bounds.origin.x, y: 0, width: display.bounds.width, height: 900)
    return Display(id: display.id, bounds: area, usableArea: area, currentSpace: nil)
  }

  /// A profile that was there and is deleted.
  func removed() throws -> ProfileID {
    let id = try add("Gone", for: [laptop])
    try library.deleteProfile(id)
    return id
  }

  /// Follows the desktop with these displays connected, and lets them settle.
  func start(with displays: [Display]) async throws {
    try await follow(displays)
    try await settle()
  }

  /// Follows the desktop without letting the displays settle.
  func follow(_ displays: [Display]) async throws {
    desktop.connect(displays)
    following = Task { [arranger] in await arranger.followDesktop() }
    try await waitUntil { settling.waiting == 1 }
  }

  func stop() {
    following?.cancel()
    settling.end()
  }

  /// Changes the connected displays without letting them settle.
  func change(to displays: [Display]) async throws {
    let waits = settling.started
    desktop.connect(displays)
    try await waitUntil { settling.started > waits && arranger.displays == displays }
  }

  func settle() async throws {
    settling.end()
    try await runWhatFollows()
  }

  /// Ends the first wait still held, and leaves those started after it.
  func settleOldestWait() async throws {
    settling.endOldest()
    try await runWhatFollows()
  }

  /// What follows a wait runs on the main actor, so it needs its turn there.
  private func runWhatFollows() async throws {
    try await Task.sleep(for: .milliseconds(5))
  }

  func connect(_ displays: [Display]) async throws {
    try await change(to: displays)
    try await settle()
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<2000 where !condition() {
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(condition())
  }
}

/// Holds each wait for settled displays until the test ends them.
@MainActor
final class SettlingDisplays {
  private(set) var started = 0
  private var continuations: [CheckedContinuation<Void, Never>] = []
  var waiting: Int { continuations.count }

  func wait() async throws {
    started += 1
    await withCheckedContinuation { continuations.append($0) }
    try Task.checkCancellation()
  }

  func end() {
    for continuation in continuations { continuation.resume() }
    continuations = []
  }

  /// As time does, which ends one wait before the next.
  func endOldest() {
    continuations.removeFirst().resume()
  }
}
