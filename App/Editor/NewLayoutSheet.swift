import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// What a new layout can start from: a blank zone, the windows on a display, or a template.
struct NewLayoutSheet: View {
  private static let columnCount = 6
  private static let spacing = 8.0
  private static let columns = Array(
    repeating: GridItem(.fixed(StartTileSize.width), spacing: spacing), count: columnCount)
  /// The width of the six columns and the spaces between them.
  private static let width =
    Double(columnCount) * StartTileSize.width + Double(columnCount - 1) * spacing

  let model: EditorModel
  /// Runs once there is a new layout, which is then the one of the model.
  let onAdd: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var chosenDisplay: DisplayID?
  @State private var problem: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("New layout")
        .font(.title2.weight(.semibold))
        .accessibilityAddTraits(.isHeader)
      starts
      Text("Templates")
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      LazyVGrid(columns: Self.columns, spacing: Self.spacing) {
        ForEach(LayoutTemplate.allCases, id: \.self) { template in
          tile(template.name, zones: template.zones()) {
            add(template.name, zones: template.zones())
          }
        }
      }
      footer
    }
    .padding(20)
    .fixedSize()
  }

  private var starts: some View {
    LazyVGrid(columns: Self.columns, alignment: .leading, spacing: Self.spacing) {
      tile("Blank", zones: Zone.blank()) { add("New layout", zones: Zone.blank()) }
      StartTile(title: "From my windows", shape: shape, action: capture) {
        Image(systemName: "macwindow.on.rectangle")
          .font(.title)
          .foregroundStyle(Color.zoneAccent)
      }
      .disabled(display == nil)
      .help("Make zones where your windows are now")
      .accessibilityLabel("From my windows, zones where your windows are now")
    }
  }

  private var footer: some View {
    VStack(alignment: .leading, spacing: 10) {
      if let problem {
        Label(problem, systemImage: "exclamationmark.triangle")
          .fixedSize(horizontal: false, vertical: true)
      }
      HStack {
        if model.arranger.displays.count > 1 {
          Picker("Windows on", selection: displayChoice) {
            ForEach(model.arranger.displays) { display in
              Text(display.name).tag(Optional(display.id))
            }
          }
          .fixedSize()
        }
        Spacer()
        Button("Cancel", role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
      }
    }
    .frame(width: Self.width)
  }

  private func tile(
    _ title: String, zones: [Zone], action: @escaping () -> Void
  ) -> some View {
    StartTile(title: title, shape: shape, action: action) { LayoutPicture(zones: zones) }
      .accessibilityLabel("\(title), \(EditorText.zoneCount(zones.count))")
  }

  /// Pictures have the shape of what the canvas stands for.
  private var shape: CGFloat { model.canvas.width / model.canvas.height }

  /// The display whose windows are used: the one picked here, else the canvas's, else the first.
  private var display: DisplayID? {
    let displays = model.arranger.displays
    let picked = displays.first { $0.id == chosenDisplay }
    return (picked ?? model.canvas.display ?? displays.first)?.id
  }

  private var displayChoice: Binding<DisplayID?> {
    Binding(
      get: { display },
      set: {
        chosenDisplay = $0
        problem = nil
      })
  }

  private func add(_ name: String, zones: [Zone]) {
    do throws(LibraryError) {
      try model.makeLayout(named: name, zones: zones)
      finish(with: nil)
    } catch {
      finish(with: LayoutsText.message(for: error))
    }
  }

  private func capture() {
    guard let display else { return }
    Task { finish(with: await model.addLayoutFromWindows(on: display)) }
  }

  /// Stays, and says why, when there is no new layout.
  private func finish(with problem: String?) {
    self.problem = problem
    if let problem {
      AccessibilityNotification.Announcement(problem).post()
    } else {
      dismiss()
      onAdd()
    }
  }
}

private enum StartTileSize {
  static let width = 124.0
  static let height = 98.0
  static let picture = CGSize(width: 104, height: 60)
}

/// A picture with its name under it, to start a layout from.
private struct StartTile<Picture: View>: View {
  let title: String
  /// Width over height of the picture.
  let shape: CGFloat
  let action: () -> Void
  @ViewBuilder let picture: Picture
  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      VStack(spacing: 8) {
        picture
          .aspectRatio(shape, contentMode: .fit)
          .frame(width: StartTileSize.picture.width, height: StartTileSize.picture.height)
        Text(title).font(.callout).lineLimit(1)
      }
      .frame(width: StartTileSize.width, height: StartTileSize.height)
      .background(
        Color.primary.opacity(isHovered ? 0.11 : 0.05), in: .rect(cornerRadius: 12)
      )
      .contentShape(.rect(cornerRadius: 12))
    }
    .buttonStyle(.plain)
    .onHover { isHovered = $0 }
  }
}
