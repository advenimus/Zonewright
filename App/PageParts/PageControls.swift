import SwiftUI

/// An icon that shows its ground only under the pointer.
struct QuietButtonStyle: ButtonStyle {
  static let size = CGSize(width: 26, height: 24)
  static let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)

  func makeBody(configuration: Configuration) -> some View {
    Quiet(configuration: configuration)
  }

  private struct Quiet: View {
    let configuration: Configuration
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
      configuration.label
        .labelStyle(.iconOnly)
        .fontWeight(.medium)
        .foregroundStyle(isEnabled ? .primary : .tertiary)
        .frame(width: size.width, height: size.height)
        .background(isHovered && isEnabled ? PageGrey.raisedCard : .clear, in: shape)
        .opacity(configuration.isPressed ? 0.6 : 1)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }
  }
}

extension ButtonStyle where Self == QuietButtonStyle {
  static var quiet: QuietButtonStyle { QuietButtonStyle() }
}

/// The "..." button with a menu.
struct DotsMenu<Content: View>: View {
  let name: String
  let isOnPicture: Bool
  let content: () -> Content

  /// `isOnPicture` gives it a ground of its own, to be seen on a picture.
  init(
    _ name: String, isOnPicture: Bool = false, @ViewBuilder content: @escaping () -> Content
  ) {
    self.name = name
    self.isOnPicture = isOnPicture
    self.content = content
  }

  var body: some View {
    Menu(content: content) {
      Image(systemName: "ellipsis")
        .fontWeight(.semibold)
        .frame(width: QuietButtonStyle.size.width, height: QuietButtonStyle.size.height)
        .background(
          isOnPicture ? AnyShapeStyle(.regularMaterial) : AnyShapeStyle(.clear),
          in: QuietButtonStyle.shape
        )
        .contentShape(.rect)
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .menuIndicator(.hidden)
    .fixedSize()
    .help(name)
    .accessibilityLabel(name)
  }
}

/// The keys of a shortcut, as quiet text.
struct KeysText: View {
  let keys: String

  init(_ keys: String) {
    self.keys = keys
  }

  var body: some View {
    Text(keys)
      .font(.callout)
      .tracking(1.5)
      .foregroundStyle(.secondary)
      .lineLimit(1)
      .fixedSize()
  }
}
