import Library
import SwiftUI

/// Light, dark, or as the system has it, each as a small desktop.
struct AppearanceTiles: View {
  @Binding var appearance: Appearance

  var body: some View {
    HStack(spacing: 14) {
      ForEach(Appearance.allCases, id: \.self) { choice in
        AppearanceTile(choice: choice, isChosen: choice == appearance) { appearance = choice }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(SettingRow.appearance.title)
  }
}

private struct AppearanceTile: View {
  private static let size = CGSize(width: 84, height: 52)

  let choice: Appearance
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    let name = choice.rawValue.capitalized
    Button(action: choose) {
      VStack(spacing: 6) {
        picture
          .frame(width: Self.size.width, height: Self.size.height)
          .clipShape(.rect(cornerRadius: 7, style: .continuous))
          .padding(3)
          .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
              .strokeBorder(Color.zoneAccent, lineWidth: 2.5)
              .opacity(isChosen ? 1 : 0)
          }
        Text(name).font(.callout).fontWeight(isChosen ? .semibold : .regular)
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("\(name) appearance")
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  /// The system's shows light on its left half and dark on its right.
  @ViewBuilder private var picture: some View {
    switch choice {
    case .light: SmallDesk().environment(\.colorScheme, .light)
    case .dark: SmallDesk().environment(\.colorScheme, .dark)
    case .system:
      ZStack {
        SmallDesk().environment(\.colorScheme, .light)
        SmallDesk().environment(\.colorScheme, .dark)
          .mask(alignment: .trailing) { Rectangle().frame(width: Self.size.width / 2) }
      }
    }
  }
}

private struct SmallDesk: View {
  private static let lines = [24.0, 32, 20]

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    ZStack {
      DrawnWallpaper()
      RoundedRectangle(cornerRadius: 4)
        .fill(scheme == .dark ? Color(white: 0.15) : .white)
        .overlay(alignment: .topLeading) {
          VStack(alignment: .leading, spacing: 4) {
            ForEach(Self.lines, id: \.self) { width in
              Capsule()
                .fill((scheme == .dark ? Color.white : .black).opacity(0.3))
                .frame(width: width, height: 2.5)
            }
          }
          .padding(6)
        }
        .frame(width: 46, height: 32)
    }
  }
}
