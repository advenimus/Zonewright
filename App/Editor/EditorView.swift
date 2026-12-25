import SwiftUI

/// Changes one layout, in place of the page of all layouts.
struct EditorView: View {
  private static let side = 28.0
  private static let inspectorWidth = 252.0
  private static let titleWidth = 270.0

  @Bindable var model: EditorModel
  @Environment(WindowNavigation.self) private var navigation
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        canvas
        if model.settings.showsInspector {
          InspectorView(model: model)
            .frame(width: Self.inspectorWidth)
            // Else it scrolls on behind the buttons on top.
            .clipped()
            .padding(.trailing, 16)
            .transition(.move(edge: .trailing).combined(with: .opacity))
        }
      }
      CanvasBar(model: model)
        .padding(.horizontal, Self.side)
        .padding(.vertical, 14)
      EditorTray(model: model)
    }
    .navigationTitle(model.layout.name)
    .toolbar { toolbar }
    .onExitCommand(perform: leave)
  }

  private var canvas: some View {
    VStack(spacing: 14) {
      ForEach(model.library.notices, id: \.self) { LibraryNoticeBanner(notice: $0) }
      CanvasView(model: model, leave: leave)
        .padding(.vertical, 10)
        // Behind the canvas, so that only a press that misses it lands here.
        .background {
          Color.clear
            .contentShape(.rect)
            .onTapGesture { model.selection = nil }
            .accessibilityHidden(true)
        }
      ZoneTools(model: model)
    }
    .padding(.horizontal, Self.side)
    .padding(.top, 6)
  }

  private func leave() {
    navigation.place.closeEditor()
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .navigation) {
      Button {
        model.askForName(of: model.layout)
      } label: {
        HStack(spacing: 6) {
          Text(model.layout.name)
            .font(.title3.weight(.semibold))
            .lineLimit(1)
          Image(systemName: "pencil").foregroundStyle(.secondary)
        }
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .disabled(!model.canEdit)
      .help("Rename")
      .accessibilityLabel("Rename \(model.layout.name)")
      // Always as wide, as the toolbar keeps the width of the name it had first.
      .frame(width: Self.titleWidth, alignment: .leading)
    }
    .sharedBackgroundVisibility(.hidden)
    ToolbarItemGroup {
      Button("Undo", systemImage: "arrow.uturn.backward") { model.undo() }
        .disabled(!model.canUndo)
        .help("Undo (Command Z)")
      Button("Redo", systemImage: "arrow.uturn.forward") { model.redo() }
        .disabled(!model.canRedo)
        .help("Redo (Shift Command Z)")
    }
    ToolbarSpacer(.fixed)
    ToolbarItemGroup {
      Menu("Import and export", systemImage: "square.and.arrow.up") {
        Button("Copy link") { model.copyLink(to: model.layout) }
        Divider()
        SharingMenuItems(model: model)
      }
      .menuIndicator(.hidden)
      .help("Share layouts as links or files, or import from another app")
      Button("Exact numbers", systemImage: "sidebar.trailing") {
        withAnimation(reducesMotion ? nil : .easeOut(duration: 0.2)) {
          model.settings.showsInspector.toggle()
        }
      }
      .help("Show or hide exact sizes, names and the grid")
    }
    ToolbarSpacer(.fixed)
    ToolbarItem {
      Button(action: leave) { Text("Done").foregroundStyle(Color.onZoneAccent) }
        .buttonStyle(.borderedProminent)
        .tint(.zoneAccent)
    }
  }
}
