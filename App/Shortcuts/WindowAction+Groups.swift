import DesktopKit
import Library
import ZoneModel

extension WindowAction {
  /// Every action, grouped by task, in the order the settings show. The order also settles which
  /// action has a shortcut that two ask for.
  @MainActor
  static func groups(displays: [Display], library: Library) -> [WindowActionGroup] {
    let zoneGroup = "Move to a Zone"
    let goes = zoneMenus.filter { ["Step to Zone", "Swap Zones"].contains($0.title) }
    let covers = zoneMenus.filter { ["Expand over Zone", "Shrink by Zone"].contains($0.title) }
    func menu(_ title: String) -> [WindowActionGroup] { menuGroups.filter { $0.title == title } }
    return [
      merged(
        "Send to a zone", [WindowActionGroup(title: zoneGroup, actions: zones + [snapWindow])]),
      merged("Go from zone to zone", goes + menu("Windows in a Zone")),
      merged("Cover more or fewer zones", covers),
      merged("Halves and thirds", menu("Halves") + menu("Thirds")),
      merged("Size and place", menu("Size and Place")),
      merged(
        "Other displays",
        menu("Move to Another Display") + displayZones(of: displays, choices: library.shortcuts)),
      merged(
        "Layouts",
        [
          WindowActionGroup(
            title: "Layouts",
            actions: [nextLayout, resetZoneSizes] + library.layouts.map(switching))
        ]),
      merged(
        "All windows",
        [WindowActionGroup(title: "All Windows", actions: [fillLayout, gatherWindows, focusMode])]),
      merged(
        "Scenes and display profiles",
        [
          WindowActionGroup(title: "Scenes", actions: library.scenes.map(restoring)),
          // The menu offers no choice while there is only one either.
          WindowActionGroup(
            title: "Display Profiles",
            actions: library.profiles.count > 1 ? library.profiles.map(activating) : []),
        ]),
    ]
    .filter { !$0.actions.isEmpty }
  }

  /// One group of several, each action still found by the title of the one it came from.
  private static func merged(
    _ title: String, _ groups: [WindowActionGroup]
  ) -> WindowActionGroup {
    WindowActionGroup(
      title: title,
      actions: groups.flatMap { group in
        group.actions.map { $0.listed(under: group.title) }
      })
  }

  /// A group for each display, left to right. One that is not connected lists only what was given a
  /// shortcut, so that it can still be seen and cleared.
  private static func displayZones(
    of displays: [Display], choices: [String: ShortcutChoice]
  ) -> [WindowActionGroup] {
    let ordered = displays.sorted {
      ($0.bounds.x, $0.bounds.y) < ($1.bounds.x, $1.bounds.y)
    }
    let connected = ordered.enumerated().map { index, display in
      let namesakes = ordered.filter { $0.name == display.name }.count
      let place = ordered.prefix(index).filter { $0.name == display.name }.count
      let name = namesakes > 1 ? "\(display.name) \(place + 1)" : display.name
      return WindowActionGroup(
        title: "Zones on \(name)",
        actions: (1...9).map { zone($0, on: display.id, named: name) })
    }
    let known = Set(displays.map(\.id))
    let absent = choices.compactMap { name, choice in
      choice.keys == nil ? nil : ShortcutName.displayZone(in: name)
    }
    .filter { !known.contains($0.display) }
    .sorted { ($0.display.rawValue, $0.number) < ($1.display.rawValue, $1.number) }
    let lost = absent.map {
      zone($0.number, on: $0.display, named: "a display that is not connected")
    }
    let others =
      lost.isEmpty
      ? [] : [WindowActionGroup(title: "Displays Not Connected", actions: lost)]
    return connected + others
  }
}
