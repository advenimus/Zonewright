import Arranging
import Library
import SwiftUI

/// The version in use, where to learn more and get help, and the licenses.
struct AboutSettings: View {
  private static let diagnosticsNote =
    "Settings, layouts, app rules and recent log lines. No window titles or app names."

  let arranger: Arranger
  /// Missing in a build that cannot check updates.
  @Environment(AppUpdates.self) private var updates: AppUpdates?
  @Environment(TourGuide.self) private var tour
  @Environment(\.openURL) private var openURL
  @State private var exportsDiagnostics = false
  @State private var showsLicenses = false

  var body: some View {
    Page {
      PageGroup {
        VersionRow(updates: updates)
        if let updates { AutomaticUpdatesRow(updates: updates) }
      }
      PagePart("Help") { help }
      PagePart("Open source") {
        PageGroup {
          PageRow(
            row: .licenses,
            note: "Zonewright is free, and anyone may read, change and share its code."
          ) {
            Button("Show licenses") { showsLicenses = true }
          }
          .sheet(isPresented: $showsLicenses) { LicensesSheet() }
        }
      }
    }
  }

  private var help: some View {
    PageGroup {
      PageRow(row: .tour) {
        Button("Show tour") { tour.show() }
      }
      if let projectPage = Bundle.main.projectPage {
        PageRow(row: .projectPage, note: "The code, the releases, and a place to report problems.")
        {
          Button("Open project page") { openURL(projectPage) }
        }
      }
      PageRow(row: .diagnostics, note: Self.diagnosticsNote) {
        Button("Export…") { exportsDiagnostics = true }
          .accessibilityLabel("Export diagnostics")
      }
      .sheet(isPresented: $exportsDiagnostics) { DiagnosticsSheet(arranger: arranger) }
    }
  }
}

private struct AutomaticUpdatesRow: View {
  @Bindable var updates: AppUpdates

  var body: some View {
    SwitchRow(
      row: .automaticUpdates, note: UpdatesText.explanation, isOn: $updates.checksByItself)
  }
}
