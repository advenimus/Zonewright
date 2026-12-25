import AppKit
import Arranging
import Library
import ServiceManagement

/// Gathers what a diagnostics export holds.
@MainActor
enum Diagnostics {
  static func report(of arranger: Arranger) async -> DiagnosticsReport {
    let log = await LogLines.recent()
    let facts = DiagnosticsFacts(
      appVersion: Bundle.main.version,
      systemVersion: ProcessInfo.processInfo.operatingSystemVersionString,
      isVoiceOverOn: NSWorkspace.shared.isVoiceOverEnabled,
      launchesAtLogin: SMAppService.mainApp.status == .enabled,
      logLines: log.lines, logSpan: log.span, hiddenWords: wordsToHide)
    return await arranger.diagnostics(facts, preferences: Preferences())
  }

  /// The names of this person and this Mac.
  private static var wordsToHide: [String] {
    let fullName = NSFullUserName()
    let parts = fullName.split(separator: " ").map(String.init).filter { $0.count > 2 }
    return [NSHomeDirectory(), Host.current().localizedName ?? "", fullName, NSUserName()] + parts
  }
}
