import SwiftUI

/// The longer explanation of a part, for those who ask.
struct HelpButton: View {
  private static let width = 320.0

  let subject: String
  let text: String

  @State private var isShown = false

  var body: some View {
    Button("About \(subject)", systemImage: "questionmark.circle") { isShown.toggle() }
      .buttonStyle(.quiet)
      .help("About \(subject)")
      .popover(isPresented: $isShown, arrowEdge: .bottom) {
        Text(text)
          .fixedSize(horizontal: false, vertical: true)
          .padding(16)
          .frame(width: Self.width, alignment: .leading)
      }
  }
}
