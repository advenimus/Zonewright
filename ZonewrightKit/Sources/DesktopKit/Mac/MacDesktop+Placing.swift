import ZoneModel

extension MacDesktop {
  private static let pauseBetweenLooks = Duration.milliseconds(20)

  public func beginPlacing(_ placements: [Placement]) async -> Task<[PlacementResult], Never> {
    let jobs = placements.enumerated().compactMap { index, placement in
      ServerWindow.find(placement.window).map {
        PlacementJob(
          index: index, number: latest.begin(placement.window), frame: placement.frame,
          margin: placement.margin, window: $0)
      }
    }
    let displays = await MainActor.run { MacDisplays.current() }
    let begun = await withTaskGroup { group in
      for jobs in Dictionary(grouping: jobs, by: \.window.owner).values {
        group.addTask { [self] in await begin(jobs, on: displays) }
      }
      return await group.reduce(into: []) { $0 += $1 }
    }
    return Task { await results(of: begun, count: placements.count) }
  }

  /// A window that was not found has no job and counts as gone.
  private func results(of begun: [BegunPlacement], count: Int) async -> [PlacementResult] {
    await withTaskGroup { group in
      for placement in begun {
        group.addTask { [self] in (placement.job.index, await result(of: placement)) }
      }
      var results = [PlacementResult](repeating: .gone, count: count)
      for await (index, result) in group { results[index] = result }
      return results
    }
  }

  /// Asks windows of one app. All are found before any is moved, as without identifiers they are told
  /// apart by their frames.
  private func begin(_ jobs: [PlacementJob], on displays: [Display]) async -> [BegunPlacement] {
    guard let owner = jobs.first?.window.owner else { return [] }
    let app = AppID(processIdentifier: owner)
    guard MacAccess.covers(app) else {
      return jobs.map { BegunPlacement(job: $0, app: app, step: .over(.needsAccess(app))) }
    }
    return await queues.run(for: owner) { [self] in
      jobs.map { ($0, find($0.window, app: app)) }.map { job, found in
        BegunPlacement(job: job, app: app, step: begin(job, found: found, app: app, on: displays))
      }
    }
  }

  private func find(
    _ window: ServerWindow, app: AppID?
  ) -> Result<AccessibilityElement, PlacementFailure> {
    do throws(AccessibilityFailure) {
      guard let element = try element(for: window) else {
        return .failure(PlacementFailure(result: Self.isClosing(window) ? .gone : .refused))
      }
      latest.keep(element, for: window.id)
      return .success(element)
    } catch {
      return .failure(PlacementFailure(result: Self.result(of: error, app: app)))
    }
  }

  private func begin(
    _ job: PlacementJob, found: Result<AccessibilityElement, PlacementFailure>, app: AppID?,
    on displays: [Display]
  ) -> PlacementStep {
    guard let display = displays.display(holding: job.frame) else { return .over(.refused) }
    switch found {
    case .failure(let failure): return .over(failure.result)
    case .success(let element):
      enhancedInterface.hold(for: job.window.owner)
      do throws(AccessibilityFailure) {
        let mover = WindowMover(window: element)
        return .settling(
          try mover.beginMove(to: job.frame, within: display.usableArea, margin: job.margin))
      } catch {
        enhancedInterface.release(for: job.window.owner)
        return .over(Self.result(of: error, app: app))
      }
    }
  }

  /// The app's queue is free between looks, so a later placement gets its turn at once.
  private func result(of begun: BegunPlacement) async -> PlacementResult {
    let job = begun.job
    var step = begun.step
    while true {
      switch step {
      case .over(let result):
        latest.end(job.number, of: job.window.id)
        return result
      case .settling(let window):
        try? await Task.sleep(for: Self.pauseBetweenLooks)
        step = await queues.run(for: job.window.owner) { [self] in
          look(at: window, for: job, app: begun.app)
        }
      }
    }
  }

  /// Runs on the app's queue, where a later placement cannot ask between the check and the look.
  private func look(
    at window: SettlingWindow, for job: PlacementJob, app: AppID?
  ) -> PlacementStep {
    var window = window
    var result: PlacementResult?
    if latest.isLatest(job.number, of: job.window.id) {
      do throws(AccessibilityFailure) {
        result = try window.look()
      } catch {
        result = Self.result(of: error, app: app)
      }
    } else {
      result = .superseded
    }
    guard let result else { return .settling(window) }
    enhancedInterface.release(for: job.window.owner)
    return .over(result)
  }

  public func placeHeld(_ placement: Placement) async -> PlacementResult {
    await moveHeld(placement.window) { mover throws(AccessibilityFailure) in
      try mover.moveHeld(to: placement.frame)
    }
  }

  public func moveHeld(_ window: WindowID, to origin: ScreenPoint) async -> PlacementResult {
    await moveHeld(window) { mover throws(AccessibilityFailure) in
      try mover.window.move(to: origin)
      return .placed
    }
  }

  public func resizeHeld(
    _ placement: Placement, keeping edge: ScreenEdge
  ) async -> PlacementResult {
    await moveHeld(placement.window) { mover throws(AccessibilityFailure) in
      try mover.resizeHeld(to: placement.frame, keeping: edge)
    }
  }

  /// Asks once, and takes over from any placement of the window that has yet to settle.
  private func moveHeld(
    _ id: WindowID,
    _ move: @escaping @Sendable (WindowMover) throws(AccessibilityFailure) -> PlacementResult
  ) async -> PlacementResult {
    guard let window = ServerWindow.find(id) else { return .gone }
    let app = window.app
    guard MacAccess.covers(app) else { return .needsAccess(app) }
    let number = latest.begin(window.id)
    defer { latest.end(number, of: window.id) }
    return await queues.run(for: window.owner) { [self] in
      switch find(window, app: app) {
      case .failure(let failure): return failure.result
      case .success(let element):
        enhancedInterface.hold(for: window.owner)
        defer { enhancedInterface.release(for: window.owner) }
        do throws(AccessibilityFailure) {
          return try move(WindowMover(window: element))
        } catch {
          return Self.result(of: error, app: app)
        }
      }
    }
  }

  private static func result(of failure: AccessibilityFailure, app: AppID?) -> PlacementResult {
    Log.desktop.notice(
      "A window was not placed: \(String(describing: failure), privacy: .public)")
    return switch failure {
    case .notAllowed: .needsAccess(app)
    case .gone: .gone
    case .notResponding, .unsupported, .ambiguous: .refused
    }
  }
}

private struct PlacementJob: Sendable {
  /// Where the result belongs in the answer.
  let index: Int
  let number: Int
  let frame: ScreenRect
  let margin: Double
  let window: ServerWindow
}

private struct BegunPlacement: Sendable {
  let job: PlacementJob
  let app: AppID?
  let step: PlacementStep
}

private enum PlacementStep: Sendable {
  case settling(SettlingWindow)
  case over(PlacementResult)
}

/// Why a window could not even be asked.
private struct PlacementFailure: Error {
  let result: PlacementResult
}
