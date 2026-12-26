import Arranging
import DesktopKit
import Library
import ZoneModel

/// What the panel says.
@MainActor
enum PanelText {
  struct Caption: Equatable {
    let text: String
    /// The shortcut that does the same from anywhere.
    var keys: String?
    var isTrouble = false
  }

  // MARK: The line under the picture

  /// What a press on the thing that is pointed at would do, or else where the window in front is.
  static func caption(in model: PanelModel) -> Caption {
    if let explained = model.panel?.explained {
      return Caption(text: explanation(of: explained), isTrouble: true)
    }
    guard let spot = model.panel?.spot else { return restingCaption(in: model) }
    if let obstacle = model.arranger.obstacle(to: spot) {
      return Caption(text: explanation(of: obstacle))
    }
    switch spot {
    case .zone(let zone):
      guard let number = number(of: zone, in: model) else { return restingCaption(in: model) }
      return Caption(
        text: "Move \(window(in: model)) to zone \(number)",
        keys: zoneAction(number, in: model).flatMap(model.keys))
    case .layout(let id):
      guard let layout = model.library.layouts.first(where: { $0.id == id }) else { break }
      return Caption(
        text: use(of: layout, in: model), keys: model.keys(of: .switching(to: layout)))
    case .newLayout: return Caption(text: "Make a new layout")
    case .action(let action):
      return Caption(
        text: explanation(of: action, isFocused: model.arranger.focusMode.isOn),
        keys: model.keys(of: action.windowAction))
    case .scene(let id):
      guard let scene = model.library.scene(id) else { break }
      return Caption(
        text: "Bring back \(apps(of: scene))", keys: model.keys(of: .restoring(scene)))
    case .banner, .display, .editLayouts, .settings, .more: break
    }
    return restingCaption(in: model)
  }

  private static func restingCaption(in model: PanelModel) -> Caption {
    if model.arranger.access == nil { return Caption(text: "Checking access") }
    if let zone = model.layoutInUse?.zones.first,
      let obstacle = model.arranger.obstacle(to: .zone(zone.id))
    {
      return Caption(text: explanation(of: obstacle))
    }
    let numbers = model.arranger.zonesOfPanelWindow.compactMap { number(of: $0, in: model) }
    if numbers.isEmpty {
      return Caption(text: "Click a zone to move \(window(in: model)) there")
    }
    let list = numbers.sorted().map { $0.formatted() }.formatted(.list(type: .and))
    let zones = numbers.count == 1 ? "zone" : "zones"
    return Caption(text: "\(window(in: model, atStart: true)) is in \(zones) \(list)")
  }

  private static func use(of layout: ZoneModel.Layout, in model: PanelModel) -> String {
    if model.layoutInUse?.id == layout.id { return "\(layout.name) is in use" }
    let isForSpace = model.display.flatMap(model.arranger.spaceWithOwnLayout) != nil
    return isForSpace ? "Use \(layout.name) in this Space" : "Use \(layout.name)"
  }

  /// The app whose window was in front.
  static func window(in model: PanelModel, atStart: Bool = false) -> String {
    model.panel?.window?.app?.appName ?? (atStart ? "The window in front" : "the window in front")
  }

  static func number(of zone: ZoneID, in model: PanelModel) -> Int? {
    model.layoutInUse?.zones.firstIndex { $0.id == zone }.map { $0 + 1 }
  }

  /// The shortcut for a zone where the window is, or for one of a named display.
  private static func zoneAction(_ number: Int, in model: PanelModel) -> WindowAction? {
    guard number >= 1, number <= WindowAction.zones.count, let display = model.display else {
      return nil
    }
    let holding = model.panel?.window.flatMap {
      model.arranger.displays.display(holding: $0.frame)
    }
    return holding == nil || holding?.id == display.id
      ? WindowAction.zones[number - 1]
      : WindowAction.zone(number, on: display.id, named: display.name)
  }

  static func explanation(of obstacle: PanelObstacle) -> String {
    switch obstacle {
    case .noAccess: "Turn on access to move windows"
    case .fullScreen: "This display is in full screen, which has no zones"
    case .noWindow: "No window is in front to move"
    case .readOnly: "Changes to your layouts are off"
    }
  }

  private static func explanation(of action: PanelAction, isFocused: Bool) -> String {
    switch action {
    case .fillLayout: "Put the windows of this display in its zones"
    case .gatherWindows: "Bring back windows that are off screen"
    case .resetZoneSizes: "Undo changes made by dragging dividers"
    case .focusMode: isFocused ? "Stop dimming" : "Dim all but the window in front"
    }
  }

  private static func apps(of scene: SavedScene) -> String {
    let names = scene.apps.map { $0.appName ?? "a missing app" }
    return names.isEmpty ? "its windows" : names.formatted(.list(type: .and))
  }

  // MARK: Names

  static func title(of action: PanelAction) -> String {
    switch action {
    case .fillLayout: "Fill"
    case .gatherWindows: "Gather"
    case .resetZoneSizes: "Reset sizes"
    case .focusMode: "Focus Mode"
    }
  }

  /// What VoiceOver says when the arrows reach something.
  static func name(of spot: PanelSpot, in model: PanelModel) -> String {
    switch spot {
    case .banner:
      return model.banner.map { "\(title(of: $0, in: model.arranger)). \(button(of: $0))" } ?? ""
    case .display(let id):
      let display = model.arranger.displays.first { $0.id == id }
      return display.map { "Show \($0.name)" } ?? ""
    case .action(let action):
      return "\(title(of: action)). \(caption(in: model).text)"
    case .scene(let id):
      let scene = model.library.scene(id)
      return "\(scene?.name ?? ""). \(caption(in: model).text)"
    case .zone, .layout, .newLayout: return caption(in: model).text
    case .editLayouts: return "Edit layouts"
    case .settings: return "Settings"
    case .more: return "More"
    }
  }

  // MARK: The banner

  static func title(of banner: PanelBanner, in arranger: Arranger) -> String {
    switch banner {
    case .accessOff: "Access is off"
    case .accessAsked(let request): AccessNoticeText(request).title
    case .windowNotAllowed(let app): "Zonewright can't move \(app?.appName ?? "this app") yet"
    case .libraryProblem(let notice): title(of: notice)
    case .lostLayout: "A layout in use was deleted"
    case .lostSpaceLayout: "The layout of a Space was deleted"
    case .tilingCompetes: "macOS is placing windows too"
    case .shortcutsPaused: "Shortcuts are paused"
    case .updateWaiting(let version): "Zonewright \(version) is ready"
    }
  }

  static func text(of banner: PanelBanner, in arranger: Arranger) -> String {
    switch banner {
    case .accessOff: "Zonewright cannot move windows."
    case .accessAsked: "Allow it in System Settings."
    case .windowNotAllowed: "Access is on for other apps only."
    case .libraryProblem(let notice): text(of: notice)
    case .lostLayout(let id):
      arranger.displays.first { $0.id == id }.map {
        "\($0.name) now uses \(arranger.library.layout(for: id).name)."
      } ?? ""
    case .lostSpaceLayout(let space, let id):
      arranger.displays.first { $0.id == id }.map {
        "\(arranger.name(of: space, on: $0)) now uses \(arranger.library.layout(for: id).name)."
      } ?? ""
    case .tilingCompetes: "They can end up in the wrong spot."
    case .shortcutsPaused: "VoiceOver uses the same keys."
    case .updateWaiting: "You choose when it is installed."
    }
  }

  static func button(of banner: PanelBanner) -> String {
    switch banner {
    case .accessOff: "Turn on"
    case .accessAsked: "Open"
    case .windowNotAllowed: "Change"
    case .libraryProblem: "Show"
    case .lostLayout, .lostSpaceLayout: "Choose"
    case .tilingCompetes, .shortcutsPaused: "Fix"
    case .updateWaiting: "Update"
    }
  }

  private static func title(of notice: LibraryNotice) -> String {
    let file = notice.file == .layouts ? "Your layouts file" : "The file of your displays"
    return switch notice.problem {
    case .restored, .startedOver: "\(file) was damaged"
    case .restoredMissing: "\(file) was missing"
    case .newerVersion: "\(file) is from a newer Zonewright"
    case .unreadable, .unreadableShowingLastGood: "\(file) could not be read"
    }
  }

  private static func text(of notice: LibraryNotice) -> String {
    switch notice.problem {
    case .restored, .restoredMissing: "The last good copy is in use."
    case .startedOver where notice.file == .layouts: "You have the starting layouts."
    case .startedOver: "Each display uses the first layout."
    case .newerVersion: "It cannot be changed here."
    case .unreadable: "Changes to it are off."
    case .unreadableShowingLastGood: "You see the last good copy. Changes are off."
    }
  }
}

extension PanelAction {
  var windowAction: WindowAction {
    switch self {
    case .fillLayout: .fillLayout
    case .gatherWindows: .gatherWindows
    case .resetZoneSizes: .resetZoneSizes
    case .focusMode: .focusMode
    }
  }

  var symbol: String {
    switch self {
    case .fillLayout: "rectangle.split.3x1.fill"
    case .gatherWindows: "arrow.down.right.and.arrow.up.left"
    case .resetZoneSizes: "arrow.counterclockwise"
    case .focusMode: "moon.fill"
    }
  }
}

extension SavedScene {
  /// Its apps, each once, in the order of its windows.
  var apps: [AppID] {
    windows.map(\.app).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
  }
}
