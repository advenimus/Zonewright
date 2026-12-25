import AppIntents
import Arranging

/// Why a Shortcuts action did not do what was asked, in words Shortcuts shows.
struct IntentFailure: Error, CustomLocalizedStringResourceConvertible {
  let message: String

  var localizedStringResource: LocalizedStringResource { "\(message)" }
}

extension Arranger {
  /// Performs the command of a Shortcuts action, and returns once it is done.
  func performForIntent(_ command: Command) async throws {
    let outcome = await perform(command)
    Log.commands.notice("Shortcuts action: \(outcome.summary, privacy: .public)")
    if let message = AutomationText.failure(of: outcome) {
      throw IntentFailure(message: message)
    }
  }
}
