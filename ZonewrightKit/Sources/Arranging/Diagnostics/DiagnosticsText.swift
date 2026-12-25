import DesktopKit
import Foundation
import Library
import ZoneModel

/// The text of each file of a report. It is in English, as it is for whoever looks at the problem.
@MainActor
enum DiagnosticsText {
  static func about(_ facts: DiagnosticsFacts, access: Access) -> String {
    let access =
      switch access {
      case .none: "none"
      case .chosenApps: "chosen apps"
      case .allApps: "all apps"
      }
    return lines([
      "Zonewright: \(facts.appVersion)",
      "macOS: \(facts.systemVersion)",
      "Access: \(access)",
      "VoiceOver: \(word(facts.isVoiceOverOn))",
    ])
  }

  static func settings(
    _ preferences: Preferences, facts: DiagnosticsFacts, library: Library
  ) -> String {
    let snapping = preferences.snapSettings
    let look = preferences.look
    let preview = preferences.holdPreview
    let focus = preferences.focusMode
    return lines([
      "Snap key: \(snapping.snapKey.rawValue)",
      "Span key: \(snapping.spanKey.rawValue)",
      "Snap at edges and corners: \(word(snapping.snapsAtEdges))",
      "Restore size when dragged away: \(word(snapping.restoresSize))",
      "Drag dividers to resize: \(word(snapping.showsDividers))",
      "Zone highlight opacity: \(percent(snapping.highlightOpacity))",
      "Gap: \(number(snapping.spacing.gap))",
      "Margin: \(number(snapping.spacing.margin))",
      "Trackpad tick: \(word(snapping.ticks))",
      "Drag from anywhere: \(preferences.dragChord?.rawValue ?? "off")",
      "Zones on the green button: \(word(preferences.offersZonesOnGreenButton))",
      "Hold the snap key to see zones: \(word(preview.isOn)), \(number(preview.delay)) s",
      "Focus Mode: \(word(focus.isOn)), dimming \(percent(focus.strength))",
      "Let links run actions: \(word(preferences.runsLinkActions))",
      "Sync with iCloud: \(synced(preferences.sync))",
      "Launch at login: \(word(facts.launchesAtLogin))",
      "Show in Dock: \(word(look.showsDockIcon))",
      "Appearance: \(look.appearance.rawValue)",
      "Accent color: \(look.accent.stored)",
      "Show zone numbers: \(word(look.showsZoneNumbers))",
      "Animate snaps: \(word(look.animatesSnaps))",
      "Default shortcuts use: \(preferences.defaultShortcutSet.rawValue)",
      "Switch profiles when displays change: \(word(preferences.switchesProfiles))",
      "Layout for each Space: \(word(preferences.usesSpaceLayouts))",
      "Show the layout's name when the Space changes: \(word(preferences.showsLayoutNames))",
      "Tour seen: \(word(preferences.hasSeenTour))",
      "Profiles: \(library.profiles.count)",
      "Scenes: \(library.scenes.count)",
      "Layouts can be changed: \(word(!library.isReadOnly))",
    ])
  }

  static func shortcuts(
    _ choices: [String: ShortcutChoice], numbers: DiagnosticsNumbers
  ) -> String {
    let changed = choices.map { name, choice in
      "\(numbers.describe(shortcut: name)): \(keys(choice.keys))"
    }
    return lines(["Shortcuts that were changed: \(changed.count)"] + changed.sorted())
  }

  static func layouts(of library: Library) -> String {
    library.layouts.enumerated().map { index, layout in
      let zones = layout.zones.enumerated().map { place, zone in
        let bounds = zone.bounds
        return "  Zone \(place + 1): left \(percent(bounds.x)), top \(percent(bounds.y)), "
          + "width \(percent(bounds.width)), height \(percent(bounds.height))"
      }
      let fills = library.fillsEmptyZones(layout.id) ? ", fills empty zones" : ""
      return lines(["Layout \(index + 1)\(fills)"] + zones)
    }
    .joined(separator: "\n")
  }

  static func rules(of library: Library, numbers: DiagnosticsNumbers) -> String {
    let rules = library.appRules.enumerated().map { index, rule in
      switch rule.action {
      case .ignore: "Rule \(index + 1): ignore"
      case .place(let zone, let display):
        "Rule \(index + 1): open in \(place(of: zone, in: library)), \(numbers.describe(display))"
      }
    }
    return lines(["App rules: \(rules.count)"] + rules)
  }

  private static func place(of zone: ZoneID, in library: Library) -> String {
    for (index, layout) in library.layouts.enumerated() {
      if let place = layout.zones.firstIndex(where: { $0.id == zone }) {
        return "zone \(place + 1) of layout \(index + 1)"
      }
    }
    return "a zone that is not there"
  }

  static func displays(
    _ displays: [Display], library: Library, numbers: DiagnosticsNumbers
  ) -> String {
    let layoutNumber = { (layout: Layout) in numbers.layout(layout.id).map(String.init) ?? "?" }
    return displays.enumerated().map { index, display in
      var text = [
        "Display \(index + 1)",
        "  Size: \(rectangle(display.bounds))",
        "  Usable area: \(rectangle(display.usableArea))",
        "  Spaces: \(spaces(of: display))",
        "  Layout: \(layoutNumber(library.layout(for: display.id)))",
      ]
      text += display.spaces.enumerated().compactMap { place, space in
        library.ownLayout(of: space.id, on: display.id).map {
          "  Layout of Space \(place + 1): \(layoutNumber($0))"
        }
      }
      return lines(text)
    }
    .joined(separator: "\n")
  }

  static func log(_ facts: DiagnosticsFacts, library: Library) -> String {
    let span =
      switch facts.logSpan {
      case .lastDay: "from the last 24 hours"
      case .sinceStart: "since it last started"
      }
    let apps = Set(library.appRules.map(\.app) + library.scenes.flatMap(\.windows).map(\.app))
    let hidden = facts.hiddenWords + apps.map(\.rawValue)
    let cleaned = facts.logLines.map { LogCleaning.clean($0, hiding: hidden) }
    return lines(["Zonewright's own lines \(span).", ""] + cleaned)
  }

  private static func spaces(of display: Display) -> String {
    guard let current = display.spaces.firstIndex(where: { $0.id == display.currentSpace }) else {
      return "not read"
    }
    let fullScreen = display.isFullScreen ? ", full screen" : ""
    return "\(display.spaces.count), showing \(current + 1)\(fullScreen)"
  }

  private static func keys(_ keys: KeyCombo?) -> String {
    guard let keys else { return "none" }
    let held: [(KeyModifiers, String)] = [
      (.function, "function"), (.control, "control"), (.option, "option"), (.shift, "shift"),
      (.command, "command"),
    ]
    let modifiers = held.filter { keys.modifiers.contains($0.0) }.map(\.1).joined(separator: " ")
    return "\(modifiers), key code \(keys.keyCode)"
  }

  private static func rectangle(_ rect: ScreenRect) -> String {
    "\(number(rect.width)) x \(number(rect.height)) at \(number(rect.x)), \(number(rect.y))"
  }

  private static func lines(_ lines: [String]) -> String {
    lines.map { $0 + "\n" }.joined()
  }

  private static func synced(_ sync: SyncSettings) -> String {
    let kinds = SyncedKind.allCases.filter(sync.kinds.contains).map(\.rawValue)
    return ([word(sync.isOn)] + (sync.isOn ? kinds : [])).joined(separator: ", ")
  }

  private static func word(_ isOn: Bool) -> String {
    isOn ? "on" : "off"
  }

  private static func percent(_ fraction: Double) -> String {
    "\(number((fraction * 1000).rounded() / 10))%"
  }

  private static func number(_ value: Double) -> String {
    value == value.rounded() ? String(format: "%.0f", value) : "\(value)"
  }
}
