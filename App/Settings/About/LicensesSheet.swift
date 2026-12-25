import SwiftUI

/// The license of Zonewright and of each part it is built with, one at a time.
struct LicensesSheet: View {
  @Environment(\.dismiss) private var dismiss
  @State private var shown = License.zonewright

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Licenses").font(.headline)
        .accessibilityAddTraits(.isHeader)
      Picker("License of", selection: $shown) {
        ForEach(License.allCases, id: \.self) { Text($0.rawValue) }
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .accessibilityLabel("License of")
      ScrollView {
        Text(shown.text)
          .font(.system(.subheadline, design: .monospaced))
          .textSelection(.enabled)
          .padding(8)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .border(.separator)
      // Else another license opens where the last one was scrolled to.
      .id(shown)
      HStack {
        Spacer()
        Button("Done") { dismiss() }
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(20)
    // Wide enough for the lines of each file as they are.
    .frame(width: 740, height: 480)
    .onExitCommand { dismiss() }
  }
}

/// Named as its file in the app.
private enum License: String, CaseIterable {
  case zonewright = "Zonewright"
  case keyboardShortcuts = "KeyboardShortcuts"
  case sparkle = "Sparkle"

  var text: String {
    guard let file = Bundle.main.url(forResource: rawValue, withExtension: "license"),
      let text = try? String(contentsOf: file, encoding: .utf8)
    else { preconditionFailure("The app has no license file for \(rawValue). See App/Licenses.") }
    return text
  }
}
