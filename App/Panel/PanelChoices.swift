import Arranging
import Library
import SwiftUI
import ZoneModel

@MainActor
private enum PanelGrid {
  static let spacing = 8.0
  static let cell =
    (PanelView.width - Double(MenuPanel.columns - 1) * spacing) / Double(MenuPanel.columns)
  static let columns = Array(
    repeating: GridItem(.fixed(cell), spacing: spacing, alignment: .top),
    count: MenuPanel.columns)
}

/// The layouts as small pictures. A click uses one on the display that the panel shows.
struct PanelLayouts: View {
  private static let picture = CGSize(
    width: PanelGrid.cell - 2 * TileLabel<NewLayoutPicture>.inset, height: 46)

  let model: PanelModel

  var body: some View {
    let size = Self.picture.fitting(shape: model.display?.usableArea.shape ?? 1.6)
    LazyVGrid(columns: PanelGrid.columns, spacing: PanelGrid.spacing) {
      ForEach(model.library.layouts) { layout in tile(for: layout, size: size) }
      tile(.newLayout, name: "New", spokenName: "New layout", isChosen: false) {
        NewLayoutPicture(size: size)
      }
    }
  }

  private func tile(for layout: ZoneModel.Layout, size: CGSize) -> some View {
    let isUsed = layout.id == model.layoutInUse?.id
    let spot = PanelSpot.layout(layout.id)
    let menu = { PanelLayoutMenu(model: model, layout: layout) }
    return tile(spot, name: layout.name, spokenName: "Use \(layout.name)", isChosen: isUsed) {
      LayoutPicture(zones: layout.zones, lit: isUsed ? .all : .none)
        .frame(width: size.width, height: size.height)
    }
    .accessibilityValue(EditorText.zoneCount(layout.zones.count))
    .accessibilityActions(menu)
    .overlay(alignment: .topTrailing) {
      if model.panel?.spot == spot, model.panel?.isSpotFromKeys == false {
        DotsMenu("More for \(layout.name)", isOnPicture: true, content: menu)
          .padding(4)
          .onHover { if $0 { model.point(at: spot, isInside: true) } }
      }
    }
    .contextMenu(menuItems: menu)
  }

  private func tile(
    _ spot: PanelSpot, name: String, spokenName: String, isChosen: Bool,
    @ViewBuilder picture: () -> some View
  ) -> some View {
    PanelSpotButton(model: model, spot: spot, name: spokenName, isChosen: isChosen) {
      TileLabel(name: name, width: Self.picture.width, isChosen: isChosen, picture: picture)
        .frame(width: PanelGrid.cell)
    }
    .help(name)
  }
}

private struct PanelLayoutMenu: View {
  let model: PanelModel
  let layout: ZoneModel.Layout

  var body: some View {
    Button("Edit") { model.leave { $0.showEditor(of: layout.id) } }
    Button("Duplicate") { model.leave { $0.duplicateLayout(layout.id) } }
      .disabled(model.library.isReadOnly)
    if let display = model.display, let space = model.arranger.currentSpace(of: display) {
      Button("Use only in this Space") {
        model.run(.switchSpaceLayout(layout.id, space, display.id))
      }
      if model.arranger.spaceWithOwnLayout(on: display) != nil {
        Button("Use for the whole display") {
          model.run(.switchWholeDisplay(layout.id, display.id))
        }
      }
    }
  }
}

/// What can be done with all windows at once.
struct PanelActions: View {
  let model: PanelModel

  var body: some View {
    HStack(spacing: 8) {
      ForEach(PanelAction.allCases, id: \.self) { action in
        let isOn = action == .focusMode && model.arranger.focusMode.isOn
        PanelSpotButton(
          model: model, spot: .action(action), name: PanelText.title(of: action),
          cornerRadius: PageShape.cornerRadius, ground: .card
        ) {
          VStack(spacing: 5) {
            Image(systemName: action.symbol)
              .font(.system(size: 14, weight: .medium))
              .frame(height: 18)
            Text(PanelText.title(of: action))
              .font(.subheadline)
              .lineLimit(1)
              .fixedSize()
          }
          .foregroundStyle(isOn ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
          .frame(maxWidth: .infinity)
          .frame(height: 52)
          .background(
            isOn ? AnyShapeStyle(Color.zoneAccent) : AnyShapeStyle(.clear), in: PageShape.card)
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
      }
    }
  }
}

/// The scenes, each with the icons of its apps.
struct PanelScenes: View {
  private static let mostIcons = 4
  private static let icon = 24.0

  let model: PanelModel

  var body: some View {
    LazyVGrid(columns: PanelGrid.columns, spacing: PanelGrid.spacing) {
      ForEach(model.library.scenes) { scene in
        let menu = { PanelSceneMenu(model: model, scene: scene) }
        PanelSpotButton(
          model: model, spot: .scene(scene.id), name: "Restore \(scene.name)",
          cornerRadius: PageShape.cornerRadius
        ) {
          VStack(spacing: 6) {
            icons(of: scene)
            Text(scene.name).font(.callout).lineLimit(1)
          }
          .padding(.horizontal, 6)
          .padding(.vertical, 8)
          .frame(width: PanelGrid.cell)
        }
        .help(scene.name)
        .contextMenu(menuItems: menu)
        .accessibilityActions(menu)
      }
    }
  }

  private func icons(of scene: SavedScene) -> some View {
    HStack(spacing: -Self.icon * 0.3) {
      ForEach(Array(scene.apps.prefix(Self.mostIcons).enumerated()), id: \.offset) { index, app in
        AppIcon(app: app, size: Self.icon).zIndex(-Double(index))
      }
    }
    .frame(height: Self.icon)
  }
}

private struct PanelSceneMenu: View {
  let model: PanelModel
  let scene: SavedScene

  var body: some View {
    Button("Restore") { model.press(.scene(scene.id)) }
    Button("Update to the current windows") { model.run(.updateScene(scene.id)) }
      .disabled(model.library.isReadOnly)
    Button("Edit scenes…") { model.leave { $0.showSettings(.automation) } }
  }
}
