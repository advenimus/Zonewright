import Arranging
import DesktopKit

/// Runs what the person asks for by shortcut or from the panel, and logs what came of it.
@MainActor
final class CommandRunner: AppPart {
  private let arranger: Arranger

  init(arranger: Arranger) {
    self.arranger = arranger
  }

  /// Outcomes are notices, which macOS keeps, so that a diagnostics export has those of earlier runs.
  func start() {
    arranger.onProfileSwitch = { outcome in
      Log.commands.notice("Display profile switch: \(outcome.summary, privacy: .public)")
    }
    arranger.onSceneRestore = { outcome in
      Log.commands.notice("Scene of a display profile: \(outcome.summary, privacy: .public)")
    }
    arranger.onNewWindow = { outcome in
      Log.commands.notice("New window: \(outcome.summary, privacy: .public)")
    }
    arranger.onDrop = { outcome in
      Log.commands.notice("Drop in a zone: \(outcome.summary, privacy: .public)")
    }
  }

  func perform(_ action: WindowAction) {
    perform(action.command, loggedAs: action.name.rawValue)
  }

  /// `window` takes the place of the focused one. `name` must not hold a layout's, window's or app's
  /// name.
  func perform(_ command: Command, on window: WindowID? = nil, loggedAs name: String) {
    perform(loggedAs: name) { [arranger] in await arranger.perform(command, on: window) }
  }

  func perform(loggedAs name: String, _ work: @escaping () async -> Outcome) {
    Task {
      let outcome = await work()
      Log.commands.notice("\(name, privacy: .public): \(outcome.summary, privacy: .public)")
    }
  }
}

extension Outcome {
  /// Says what happened without naming a window or an app.
  var summary: String {
    switch self {
    case .done: "done"
    case .adjusted: "done, at another size"
    case .refused(let reason): "refused, \(reason)"
    case .needsAccess: "needs access"
    case .nothingToDo(let reason): "nothing to do, \(reason)"
    }
  }
}
