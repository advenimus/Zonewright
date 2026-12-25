import AppKit
import Arranging
import SwiftUI

/// Shows everything that goes into the zip, then saves it where the person says.
struct DiagnosticsSheet: View {
  private static let failure = "The zip could not be saved. Try another place."

  let arranger: Arranger

  @Environment(\.dismiss) private var dismiss
  @State private var report: DiagnosticsReport?
  @State private var shown = ""
  @State private var failed = false

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Export Diagnostics").font(.headline)
          .accessibilityAddTraits(.isHeader)
        Text("This is everything in the zip. Zonewright sends nothing by itself.")
          .foregroundStyle(.secondary)
      }
      if let report {
        DiagnosticsContents(report: report, shown: $shown)
      } else {
        ProgressView("Reading the log…")
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
      if failed {
        Label(Self.failure, systemImage: "exclamationmark.triangle")
      }
      HStack {
        Spacer()
        Button("Cancel", role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
        Button("Save…", action: save)
          .keyboardShortcut(.defaultAction)
          .disabled(report == nil)
      }
    }
    .padding(20)
    .frame(width: 560, height: 420)
    .task {
      let gathered = await Diagnostics.report(of: arranger)
      shown = gathered.files.first?.id ?? ""
      report = gathered
    }
  }

  private func save() {
    guard let report else { return }
    Task {
      let panel = NSSavePanel()
      panel.allowedContentTypes = [.zip]
      panel.nameFieldStringValue = DiagnosticsReport.folderName
      guard await panel.isConfirmed(), let destination = panel.url else { return }
      do {
        try report.writeZip(to: destination)
        dismiss()
      } catch {
        Log.settings.error(
          "The diagnostics zip was not saved: \((error as NSError).code, privacy: .public)")
        failed = true
        AccessibilityNotification.Announcement(Self.failure).post()
      }
    }
  }
}

/// The files of a report, one at a time.
struct DiagnosticsContents: View {
  let report: DiagnosticsReport
  @Binding var shown: String

  var body: some View {
    Picker("File", selection: $shown) {
      ForEach(report.files) { file in
        Text(Self.title(of: file)).tag(file.id)
      }
    }
    .pickerStyle(.segmented)
    .labelsHidden()
    .accessibilityLabel("File in the zip")
    if let file = report.files.first(where: { $0.id == shown }) {
      // A constant keeps the text as it is, while it can still be read through and copied.
      TextEditor(text: .constant(file.text))
        .font(.system(.body, design: .monospaced))
        .accessibilityLabel("Contents of \(Self.title(of: file))")
        .border(.separator)
    }
  }

  private static func title(of file: DiagnosticsReport.File) -> String {
    (file.name as NSString).deletingPathExtension.capitalized
  }
}
