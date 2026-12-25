import SwiftUI
import ZoneModel

/// One zone on the canvas, and what VoiceOver can do with it.
struct CanvasZone: View {
  let model: EditorModel
  let zone: Zone
  let number: Int
  let frame: CGRect
  /// Whether it lies over a part of the selected zone.
  let coversSelected: Bool

  private static let sides: [(name: String, edge: ZoneEdges)] = [
    ("left", .left), ("right", .right), ("above", .top), ("below", .bottom),
  ]

  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceTransparency) private var reducesTransparency

  private var isSelected: Bool { model.selection == zone.id }

  var body: some View {
    Rectangle()
      // A veil rather than a material: the picture behind is smooth, so there is nothing to blur.
      .fill(Color(nsColor: .windowBackgroundColor).opacity(veil))
      .overlay {
        if isSelected {
          Rectangle().fill(Color.zoneAccent.opacity(reducesTransparency ? 1 : 0.76))
        }
      }
      .overlay {
        Rectangle().strokeBorder(
          .primary.opacity(contrast == .increased ? 1 : 0.5),
          lineWidth: contrast == .increased ? 1.5 : 0.5)
      }
      .frame(width: frame.width, height: frame.height)
      .offset(x: frame.minX, y: frame.minY)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(EditorText.zone(number, name: zone.name))
      .accessibilityValue(EditorText.place(of: zone))
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
      .accessibilitySortPriority(Double(-number))
      .accessibilityAction { model.selection = zone.id }
      .accessibilityActions { actions }
  }

  /// Over the selected zone it is thicker. Else this one would look selected too.
  private var veil: Double {
    if reducesTransparency { 0.92 } else if coversSelected { 0.8 } else { 0.45 }
  }

  @ViewBuilder private var actions: some View {
    Button("Select") { model.selection = zone.id }
    if model.canEdit {
      step("Move Left", .left, resizes: false)
      step("Move Right", .right, resizes: false)
      step("Move Up", .top, resizes: false)
      step("Move Down", .bottom, resizes: false)
      step("Make Wider", .right, resizes: true)
      step("Make Narrower", .left, resizes: true)
      step("Make Taller", .bottom, resizes: true)
      step("Make Shorter", .top, resizes: true)
      onThisZone("Split into Left and Right") { model.split(.leftAndRight) }
      onThisZone("Split into Top and Bottom") { model.split(.topAndBottom) }
      ForEach(Self.sides, id: \.name) { side in
        if let other = model.joinNumber(of: zone.id, toward: side.edge) {
          onThisZone("Join with Zone \(other)") { model.join(toward: side.edge) }
        }
      }
      onThisZone("Duplicate") { model.duplicate() }
      onThisZone("Delete") { model.delete() }
    }
  }

  /// The model's commands act on the selected zone, so this one is selected first.
  private func onThisZone(_ title: String, _ command: @escaping () -> Void) -> some View {
    Button(title) {
      model.selection = zone.id
      command()
    }
  }

  private func step(_ title: String, _ toward: ZoneEdges, resizes: Bool) -> some View {
    Button(title) { model.step(zone.id, toward: toward, resizes: resizes) }
  }
}
