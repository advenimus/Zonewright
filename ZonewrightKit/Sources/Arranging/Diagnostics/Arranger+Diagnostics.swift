import DesktopKit
import Library
import ZoneModel

extension Arranger {
  /// Everything of a diagnostics export, as it stands now.
  public func diagnostics(
    _ facts: DiagnosticsFacts, preferences: Preferences
  ) async -> DiagnosticsReport {
    let snapshot = await desktop.snapshot()
    let numbers = DiagnosticsNumbers(library: library, displays: snapshot.displays)
    return DiagnosticsReport(files: [
      .init(name: "about.txt", text: DiagnosticsText.about(facts, access: snapshot.access)),
      .init(
        name: "settings.txt",
        text: DiagnosticsText.settings(preferences, facts: facts, library: library)),
      .init(
        name: "shortcuts.txt",
        text: DiagnosticsText.shortcuts(library.shortcuts, numbers: numbers)),
      .init(name: "layouts.txt", text: DiagnosticsText.layouts(of: library)),
      .init(name: "rules.txt", text: DiagnosticsText.rules(of: library, numbers: numbers)),
      .init(
        name: "displays.txt",
        text: DiagnosticsText.displays(snapshot.displays, library: library, numbers: numbers)),
      .init(name: "log.txt", text: DiagnosticsText.log(facts, library: library)),
    ])
  }
}
