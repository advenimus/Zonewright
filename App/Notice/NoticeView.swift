import SwiftUI

/// Something to tell the person while they work elsewhere, with one thing they can do about it.
struct NoticeView: View {
  let title: String
  let explanation: String
  /// Nil when there is nothing to do about it but dismiss it.
  var actionTitle: String?
  var action: () -> Void = {}
  var dismissTitle = "Not Now"
  let onDismiss: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.headline)
          .accessibilityAddTraits(.isHeader)
        Text(explanation)
          .foregroundStyle(.secondary)
      }
      HStack {
        Spacer()
        Button(dismissTitle, action: onDismiss)
        if let actionTitle {
          Button(actionTitle, action: action)
            .buttonStyle(.borderedProminent)
        }
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(16)
    .frame(width: 360)
    .background(Color(nsColor: .windowBackgroundColor), in: .rect(cornerRadius: 20))
    .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.separator) }
    // The panel never becomes the active window, which would otherwise dim its buttons.
    .environment(\.appearsActive, true)
  }
}
