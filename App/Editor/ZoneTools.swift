import SwiftUI
import ZoneModel

/// What can be done with the selected zone, on glass under the canvas.
struct ZoneTools: View {
  private static let joins: [(edge: ZoneEdges, side: String)] = [
    (.left, "on the left"), (.right, "on the right"), (.top, "above"), (.bottom, "below"),
  ]

  let model: EditorModel

  var body: some View {
    HStack(spacing: 4) {
      if let number = model.selectedNumber {
        Text("Zone \(number)").fontWeight(.semibold).padding(.trailing, 4)
        line
        Text("Split").padding(.leading, 8).accessibilityHidden(true)
        split("Split into left and right", "square.split.2x1", .leftAndRight)
        split("Split into top and bottom", "square.split.1x2", .topAndBottom)
        line
        join
        line
        Button("Duplicate", systemImage: "plus.square.on.square") { model.duplicate() }
          .help("Duplicate zone")
        Button("Delete", systemImage: "trash") { model.delete() }
          .help("Delete zone")
      } else {
        Text("Click a zone or press its number, or drag on empty space to draw one")
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .padding(.horizontal, 6)
      }
    }
    .buttonStyle(ToolButtonStyle())
    .disabled(!model.canEdit)
    .padding(.horizontal, 14)
    .frame(height: 44)
    .glassEffect(.regular, in: .capsule)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Zone")
  }

  private var line: some View {
    Rectangle().fill(PageGrey.hairline).frame(width: 1, height: 20)
  }

  private func split(_ title: String, _ symbol: String, _ axis: SplitAxis) -> some View {
    Button(title, systemImage: symbol) { model.split(axis) }
      .labelStyle(.iconOnly)
      .disabled(!model.canSplit(axis))
      .help(title)
  }

  private var join: some View {
    let others = Self.joins.map { ($0, model.joinNumber(toward: $0.edge)) }
    return Menu {
      ForEach(others, id: \.0.side) { join, other in
        Button(other.map { "With zone \($0) \(join.side)" } ?? "No zone to join \(join.side)") {
          model.join(toward: join.edge)
        }
        .disabled(other == nil)
      }
    } label: {
      Label("Join", systemImage: "arrow.right.and.line.vertical.and.arrow.left")
    }
    .menuStyle(.button)
    .menuIndicator(.hidden)
    .fixedSize()
    .disabled(others.allSatisfy { $0.1 == nil })
    .help("Join with a zone beside it")
  }
}

/// A symbol with or without its word, on a ground that shows only under the pointer.
private struct ToolButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    Tool(configuration: configuration)
  }

  private struct Tool: View {
    let configuration: Configuration
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
      configuration.label
        .foregroundStyle(isEnabled ? .primary : .tertiary)
        .padding(.horizontal, 9)
        .frame(height: 30)
        .background(isHovered && isEnabled ? PageGrey.raisedCard : .clear, in: .capsule)
        .opacity(configuration.isPressed ? 0.6 : 1)
        .contentShape(.capsule)
        .onHover { isHovered = $0 }
    }
  }
}
