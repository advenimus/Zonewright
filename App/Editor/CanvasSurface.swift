import SwiftUI
import ZoneModel

/// A picture of a display with its zones: frosted, square cornered and set apart by hairlines.
struct CanvasSurface: View {
  let model: EditorModel
  let size: CGSize
  let showsFocus: Bool
  @State private var hovered: ZoneGrab?
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    let layout = model.shown
    ZStack(alignment: .topLeading) {
      WallpaperPicture(of: model.canvas.display?.id)
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
      ForEach(drawingOrder(of: layout), id: \.zone.id) { entry in
        CanvasZone(
          model: model, zone: entry.zone, number: entry.number, frame: entry.zone.frame(in: size),
          coversSelected: coversSelected(entry.zone, in: layout))
      }
      if showsGrid {
        // Over the zones, so that the lines they snap to can be seen.
        GridLines(columns: model.settings.columns, rows: model.settings.rows)
          .stroke(.primary.opacity(0.1), lineWidth: 0.5)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
      }
      numbers(of: layout)
      if let selected = model.selectedZone {
        SelectionFrame(frame: selected.frame(in: size))
      }
      if layout.zones.isEmpty {
        Text("Drag to draw a zone")
          .font(.callout)
          .foregroundStyle(.secondary)
          .frame(width: size.width, height: size.height)
          .allowsHitTesting(false)
      }
    }
    .overlay {
      Rectangle()
        .strokeBorder(
          showsFocus
            ? Color(nsColor: .keyboardFocusIndicatorColor)
            : Color.primary.opacity(contrast == .increased ? 1 : 0.35),
          lineWidth: showsFocus ? 3 : 1
        )
        .padding(showsFocus ? -3 : 0)
        .allowsHitTesting(false)
    }
    .onContinuousHover { phase in
      if case .active(let point) = phase { hovered = grab(at: point) } else { hovered = nil }
    }
    .pointerStyle(pointer)
  }

  /// The grid is there to aim at, and out of the way otherwise.
  private var showsGrid: Bool {
    model.settings.snapsToGrid && (model.settings.showsInspector || model.drag != nil)
  }

  private func coversSelected(_ zone: Zone, in layout: ZoneModel.Layout) -> Bool {
    let order = layout.stacked(selected: model.selection)
    guard let selected = order.firstIndex(where: { $0.id == model.selection }),
      let place = order.firstIndex(of: zone)
    else { return false }
    let shared = zone.frame(in: size).intersection(order[selected].frame(in: size))
    return place > selected && shared.width > 1 && shared.height > 1
  }

  /// In the order a press looks for them, so that the one seen is the one taken.
  private func drawingOrder(of layout: ZoneModel.Layout) -> [(number: Int, zone: Zone)] {
    let numbers = Dictionary(
      uniqueKeysWithValues: layout.zones.enumerated().map { ($0.element.id, $0.offset + 1) })
    return layout.stacked(selected: model.selection).compactMap { zone in
      numbers[zone.id].map { (number: $0, zone: zone) }
    }
  }

  /// Over every zone, so that no zone veils the number of another.
  @ViewBuilder private func numbers(of layout: ZoneModel.Layout) -> some View {
    if let canvas = try? ScreenRect(x: 0, y: 0, width: size.width, height: size.height) {
      let parts = layout.numberAreas(on: canvas, selected: model.selection, side: ZoneNumber.side)
      ForEach(drawingOrder(of: layout), id: \.zone.id) { entry in
        if let part = parts[entry.zone.id] {
          ZoneNumber(
            number: entry.number, name: entry.zone.name, part: part,
            isSelected: entry.zone.id == model.selection)
        }
      }
    }
  }

  private func grab(at point: CGPoint) -> ZoneGrab? {
    guard model.canEdit,
      let canvas = try? ScreenRect(x: 0, y: 0, width: size.width, height: size.height)
    else { return nil }
    return model.shown.grab(
      at: ScreenPoint(x: point.x, y: point.y), on: canvas, selected: model.selection,
      reach: ZoneDrag.grabReach)
  }

  private var pointer: PointerStyle? {
    if let drag = model.drag, !drag.isCancelled, let grab = drag.grab {
      return style(of: grab.edges, isHeld: true)
    }
    guard let hovered else { return model.canEdit ? .rectSelection : nil }
    return style(of: hovered.edges, isHeld: false)
  }

  private func style(of edges: ZoneEdges, isHeld: Bool) -> PointerStyle {
    let positions: [(ZoneEdges, FrameResizePosition)] = [
      (.left, .leading), (.right, .trailing), (.top, .top), (.bottom, .bottom),
      ([.left, .top], .topLeading), ([.right, .top], .topTrailing),
      ([.left, .bottom], .bottomLeading), ([.right, .bottom], .bottomTrailing),
    ]
    guard let position = positions.first(where: { $0.0 == edges })?.1 else {
      return isHeld ? .grabActive : .grabIdle
    }
    return .frameResize(position: position)
  }
}

private struct GridLines: Shape {
  let columns: Int
  let rows: Int

  func path(in rect: CGRect) -> Path {
    Path { path in
      for column in 1..<max(columns, 1) {
        let x = rect.minX + rect.width * Double(column) / Double(columns)
        path.move(to: CGPoint(x: x, y: rect.minY))
        path.addLine(to: CGPoint(x: x, y: rect.maxY))
      }
      for row in 1..<max(rows, 1) {
        let y = rect.minY + rect.height * Double(row) / Double(rows)
        path.move(to: CGPoint(x: rect.minX, y: y))
        path.addLine(to: CGPoint(x: rect.maxX, y: y))
      }
    }
  }
}
