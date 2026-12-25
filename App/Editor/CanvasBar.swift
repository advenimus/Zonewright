import DesktopKit
import SwiftUI
import ZoneModel

/// Under the canvas: its shape, a new zone, and what can be done with the layout on a display.
struct CanvasBar: View {
  let model: EditorModel

  var body: some View {
    HStack(spacing: 10) {
      shape
      Button("Add zone", systemImage: "plus") { model.addZone() }
        .disabled(!model.canEdit)
      Spacer(minLength: 0)
      if let display = model.canvas.display {
        Button("Preview on display", systemImage: "eye") { model.preview(on: display) }
          .help("Show the zones on \(display.name) for a moment")
        use(on: display)
      } else {
        displayMenu("Preview on display", item: \.name) { model.preview(on: $0) }
        displayMenu("Use on display") {
          model.usesSpaceLayout(on: $0) ? "\($0.name), this Space" : $0.name
        } action: {
          model.use(model.layout.id, on: $0)
        }
      }
    }
  }

  private var shape: some View {
    let displays = model.arranger.displays
    return Picker("Canvas shape", selection: choice) {
      Section("Displays") {
        ForEach(displays) { display in
          Text(displays.count > 1 ? display.name : "Shape of your display")
            .tag(CanvasChoice.display(display.id))
        }
      }
      Section("Shapes") {
        ForEach(CommonShape.allCases, id: \.self) { shape in
          Text(shape.title).tag(CanvasChoice.common(shape))
        }
      }
    }
    .labelsHidden()
    .frame(maxWidth: 220)
    // Only as wide as its choice. Without this the frame takes all of its 220 points.
    .fixedSize()
    .help(
      "Draw the canvas in the shape of a display or a screen. It is now "
        + EditorText.shape(width: model.canvas.width, height: model.canvas.height))
  }

  @ViewBuilder private func use(on display: Display) -> some View {
    let isForSpace = model.usesSpaceLayout(on: display)
    if model.isUsed(on: display) {
      Label(isForSpace ? "In use in this Space" : "In use", systemImage: "checkmark")
        .foregroundStyle(.secondary)
        .padding(.leading, 4)
    } else {
      Button(isForSpace ? "Use in this Space" : "Use on this display") {
        model.use(model.layout.id, on: display)
      }
    }
  }

  /// For a canvas that is no display's shape, the display has to be named.
  private func displayMenu(
    _ title: String, item: @escaping (Display) -> String, action: @escaping (Display) -> Void
  ) -> some View {
    Menu(title) {
      ForEach(model.arranger.displays) { display in
        Button(item(display)) { action(display) }
      }
    }
    .fixedSize()
    .disabled(model.arranger.displays.isEmpty)
  }

  private var choice: Binding<CanvasChoice> {
    Binding(
      get: {
        if let display = model.canvas.display { return .display(display.id) }
        return model.canvasChoice ?? .common(.sixteenByTen)
      },
      set: { model.canvasChoice = $0 })
  }
}
