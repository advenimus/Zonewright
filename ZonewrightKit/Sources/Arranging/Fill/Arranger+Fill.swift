import DesktopKit
import ZoneModel

extension Arranger {
  /// Places the windows on the focused window's display into the zones of its layout. Without a
  /// focused window the front one tells which display. A display that is named is filled instead.
  func fillLayout(on named: DisplayID? = nil) async -> Outcome {
    let focused = await focusedWindow()
    let snapshot = await plannedSnapshot()
    guard snapshot.access != .none else { return .needsAccess([]) }
    let window = snapshot.windows.first { $0.id == focused } ?? snapshot.windows.first
    let display =
      named.map { id in snapshot.displays.first { $0.id == id } }
      ?? window.flatMap { snapshot.displays.display(holding: $0.frame) }
    guard let display else { return .nothingToDo(named == nil ? .noWindows : .noSuchDisplay) }
    guard layout(for: display) != nil else { return .nothingToDo(.fullScreenSpace) }

    let shown = snapshot.windows(on: display).filter { !library.ignores($0.app) }
    // The apps' own lists leave out the unseen windows that some of them have.
    let listed = await desktop.windows(of: Set(shown.compactMap(\.app)))
    let real = Set(listed.windows.map(\.id))
    var denied: Set<AppID> = []
    let windows =
      (shown.filter { $0.id == focused } + shown.filter { $0.id != focused }).filter { window in
        guard let app = window.app else { return true }
        guard !listed.denied.contains(app) else {
          denied.insert(app)
          return false
        }
        return real.contains(window.id)
      }
    let frames = zonedArea(of: display).framesToFill(windows.map(\.frame))
    let moves = zip(windows, frames).map { (window: $0, frame: $1) }

    if !moves.isEmpty {
      fillRun = FillRun(
        steps: Dictionary(
          uniqueKeysWithValues: moves.map { ($0.window.id, step(filling: $0.window, to: $0.frame)) }
        ),
        focused: snapshot.windows.first { $0.id == focused })
    }
    let results = await place(moves)
    return outcome(of: zip(moves, results).map { ($0.window.id, $1) }, denied: denied)
  }

  /// A window that is still as filled keeps where it was before that, so that filling again does
  /// not lose it.
  private func step(filling window: Window, to frame: ScreenRect) -> FillStep {
    if isAsFilled(window), let earlier = fillRun.steps[window.id] {
      return FillStep(before: earlier.before, asked: frame, wasFree: earlier.wasFree)
    }
    let wasFree = freeFrames.freeFrame(of: window) == nil
    return FillStep(before: window.frame, asked: frame, wasFree: wasFree)
  }

  /// Whether Restore Last on this window takes the last fill back. So it does on a window that is as
  /// filled, and on the focused one of the fill when that stayed as it was and others did not.
  func takesBackFill(from window: Window, in snapshot: DesktopSnapshot) -> Bool {
    if isAsFilled(window) { return true }
    return window == fillRun.focused && freeFrames.freeFrame(of: window) == nil
      && snapshot.windows.contains(where: isAsFilled)
  }

  /// Whether the window is where the last fill put it, or on its way there.
  private func isAsFilled(_ window: Window) -> Bool {
    guard let step = fillRun.steps[window.id] else { return false }
    return (movesUnderWay[window.id]?.place.frame ?? freeFrames.room(of: window)) == step.asked
  }

  /// Returns the windows that are still as the last fill left them to where they were before it.
  func undoFill(in snapshot: DesktopSnapshot) async -> Outcome {
    let moves = snapshot.windows.filter(isAsFilled).compactMap { window in
      fillRun.steps[window.id].map { step in
        (window: window, frame: snapshot.displays.reachable(step.before, from: window))
      }
    }
    let freed = Set(moves.map(\.window.id).filter { fillRun.steps[$0]?.wasFree == true })
    fillRun = FillRun()
    let results = await place(moves, freeing: freed)
    return outcome(of: zip(moves, results).map { ($0.window.id, $1) })
  }
}
