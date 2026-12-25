import AppKit
import Library
import SwiftUI

/// The accent colour: the system's, a preset, or one's own.
struct AccentRow: View {
  private static let swatch = 16.0

  @Binding var accent: AccentChoice

  var body: some View {
    HStack(spacing: 3) {
      swatch(.system, named: "System accent color")
      ForEach(AccentPreset.allCases, id: \.self) { preset in
        swatch(.preset(preset), named: preset.rawValue.capitalized)
      }
      ColorPicker("Custom color", selection: custom, supportsOpacity: false)
        .labelsHidden()
        .help("Custom color")
        // Else VoiceOver reads how macOS writes the colour in use.
        .accessibilityValue(customValue)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(SettingRow.accent.title)
  }

  private func swatch(_ choice: AccentChoice, named name: String) -> some View {
    let isChosen = accent == choice
    return Button {
      accent = choice
    } label: {
      Circle()
        .fill(fill(of: choice))
        .overlay { Circle().strokeBorder(.primary.opacity(0.2), lineWidth: 1) }
        .frame(width: Self.swatch, height: Self.swatch)
        .padding(3)
        .overlay { Circle().strokeBorder(.primary, lineWidth: 2).opacity(isChosen ? 1 : 0) }
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .help(name)
    .accessibilityLabel(name)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  /// The system's is drawn in several colours, as macOS draws that choice.
  private func fill(of choice: AccentChoice) -> AnyShapeStyle {
    guard choice == .system else { return AnyShapeStyle(Color(choice)) }
    return AnyShapeStyle(
      AngularGradient(colors: [.blue, .purple, .red, .yellow, .green, .blue], center: .center))
  }

  private var customValue: String {
    if case .custom = accent { "Chosen" } else { "Not chosen" }
  }

  private var custom: Binding<Color> {
    Binding {
      Color(accent)
    } set: {
      if let color = RGB($0) { accent = .custom(color) }
    }
  }
}

extension RGB {
  fileprivate init?(_ color: Color) {
    guard let color = NSColor(color).usingColorSpace(.sRGB) else { return nil }
    self.init(
      red: Self.channel(color.redComponent), green: Self.channel(color.greenComponent),
      blue: Self.channel(color.blueComponent))
  }

  private static func channel(_ value: CGFloat) -> UInt8 {
    UInt8((min(max(value, 0), 1) * 255).rounded())
  }
}
