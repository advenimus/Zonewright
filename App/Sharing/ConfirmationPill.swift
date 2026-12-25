import SwiftUI

/// Words for something that was done. A new one, even with the same words, is shown afresh.
struct Confirmation: Equatable {
  let id = UUID()
  let text: String
}

/// Shows a confirmation on glass for a moment. VoiceOver is told by whoever makes it.
struct ConfirmationPill: View {
  private static let time = Duration.seconds(2.5)

  @Binding var confirmation: Confirmation?

  var body: some View {
    if let shown = confirmation {
      Label(shown.text, systemImage: "checkmark")
        .lineLimit(1)
        .padding(.horizontal, 16)
        .frame(height: 36)
        .glassEffect(.regular, in: .capsule)
        .padding(16)
        .accessibilityHidden(true)
        .task(id: shown.id) {
          // Cancelled when another takes its place, which then has its own time.
          do {
            try await Task.sleep(for: Self.time)
          } catch {
            return
          }
          confirmation = nil
        }
    }
  }
}
