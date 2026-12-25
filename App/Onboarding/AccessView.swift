import DesktopKit
import SwiftUI

struct AccessView: View {
  let message: AccessMessage
  let onDone: () -> Void

  var body: some View {
    VStack(spacing: 20) {
      SnappedWindowPicture()
        .frame(width: 176, height: 104)
        .accessibilityHidden(true)
      VStack(spacing: 8) {
        Text(message.title)
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        Text(message.explanation)
          .foregroundStyle(.secondary)
      }
      .multilineTextAlignment(.center)
      steps
      buttons
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(.horizontal, 32)
    .padding(.top, 40)
    .padding(.bottom, 28)
    .frame(width: 440)
  }

  private var steps: some View {
    VStack(alignment: .leading, spacing: 10) {
      ForEach(Array(message.steps.enumerated()), id: \.offset) { index, text in
        step(index + 1, text)
      }
      if let note = message.note {
        Text(note)
          .font(.callout)
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func step(_ number: Int, _ text: String) -> some View {
    Label {
      Text(text)
    } icon: {
      Image(systemName: "\(number).circle.fill")
        .foregroundStyle(.tint)
    }
    // Read with its number, which is only drawn.
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Step \(number), \(text)")
  }

  private var buttons: some View {
    HStack(spacing: 12) {
      if message.hasDoneButton {
        Button("Done", action: onDone)
      } else {
        Button("Show Zonewright in Finder") {
          NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        }
      }
      Button("Open System Settings") {
        SystemSettingsPage.accessibility.open()
      }
      .buttonStyle(.borderedProminent)
      .keyboardShortcut(.defaultAction)
    }
    .controlSize(.large)
  }
}

#Preview("Access needed") { AccessView(message: .accessNeeded) {} }
#Preview("Access removed") { AccessView(message: .accessRemoved) {} }
#Preview("Change chosen apps") { AccessView(message: .changeChosenApps) {} }
