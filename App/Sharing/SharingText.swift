import ZoneModel

/// What importing, exporting and layout links say.
enum SharingText {
  static func cannotImport(_ file: String, because error: LayoutFileError) -> String {
    switch error {
    case .notLayoutFile: "\(file) is not a file Zonewright can import."
    case .newerVersion: "\(file) is from a newer Zonewright. Update Zonewright to open it."
    case .damaged: "\(file) is damaged and cannot be read."
    case .tooLarge: "\(file) is too large to import."
    case .tooManyLayouts: "\(file) holds more than \(LayoutFile.maximumLayouts) layouts."
    case .tooManyZones:
      "\(file) has a layout with more than \(LayoutFile.maximumZones) zones."
    case .nameTooLong:
      "\(file) has a name longer than \(LayoutFile.maximumNameLength) characters."
    case .noLayouts: "\(file) holds no custom layouts."
    case .noShortcuts: "\(file) holds no shortcuts."
    case .unreadable, .unwritable: "\(file) could not be opened."
    }
  }

  static func cannotExport(because error: LayoutFileError) -> String {
    switch error {
    case .tooLarge: "That is too much for one file. Export fewer layouts."
    case .tooManyLayouts:
      "A file holds up to \(LayoutFile.maximumLayouts) layouts. Export fewer."
    case .tooManyZones:
      "A layout with more than \(LayoutFile.maximumZones) zones cannot be shared."
    case .nameTooLong:
      "A layout or zone name is longer than \(LayoutFile.maximumNameLength) characters. "
        + "Shorten it, then export again."
    case .notLayoutFile, .newerVersion, .damaged, .noLayouts, .noShortcuts, .unreadable,
      .unwritable:
      "The file could not be saved. Check that you can save in that folder."
    }
  }

  static func cannotAdd(linkBecause error: LayoutLinkError) -> String {
    switch error {
    case .notLayoutLink:
      "That is not a Zonewright layout link. Copy the whole link, then try again."
    case .newerVersion:
      "This link is from a newer Zonewright. Update Zonewright to add its layout."
    case .damaged: "This link is damaged and cannot be read. Copy the whole link, then try again."
    case .tooLarge: "This link is too large to be a layout link."
    case .tooManyZones:
      "This link is too large. Its layout has more than \(LayoutFile.maximumZones) zones."
    case .nameTooLong:
      "This link is too large. A name in it is longer than "
        + "\(LayoutFile.maximumNameLength) characters."
    }
  }

  static func cannotCopyLink(because error: LayoutLinkError) -> String {
    switch error {
    case .tooLarge: "This layout is too large for a link. Export it to a file instead."
    case .tooManyZones:
      "A layout with more than \(LayoutFile.maximumZones) zones cannot be shared."
    case .nameTooLong:
      "A layout or zone name is longer than \(LayoutFile.maximumNameLength) characters. "
        + "Shorten it, then copy again."
    case .notLayoutLink, .newerVersion, .damaged: "The link could not be made."
    }
  }

  static let clipboardRefused = "The link could not be copied. Try again."

  static func linkCopied(_ name: String) -> String {
    "Link to \(name) copied"
  }

  static func renamed(from name: String, to new: String) -> String {
    "Will be added as \(new), as \(name) is taken."
  }

  static func importButton(_ count: Int) -> String {
    count == 1 ? "Add 1 Layout" : "Add \(count) Layouts"
  }

  static let chooseFiles =
    "Choose Zonewright layouts, FancyZones custom-layouts.json or a Rectangle config."

  static func importOnItsOwn(_ file: String) -> String {
    "\(file) holds Rectangle shortcuts. Import it on its own."
  }

  static func newKeys(_ keys: String, now: String?) -> String {
    "\(keys), now \(now ?? "none")"
  }

  static func loses(_ action: String, _ keys: String, to other: String) -> String {
    "\(action) loses \(keys), which goes to \(other)."
  }

  static func shared(_ keys: String, by action: String, and other: String) -> String {
    "The file gives \(keys) to \(action) and \(other). Only \(action) gets it."
  }

  static func unusable(_ action: String) -> String {
    "\(action): a shortcut needs Control, Option or Command."
  }

  static func alreadySet(_ count: Int) -> String {
    count == 1 ? "1 shortcut already matches." : "\(count) shortcuts already match."
  }

  static func changeButton(_ count: Int) -> String {
    count == 1 ? "Change 1 Shortcut" : "Change \(count) Shortcuts"
  }

  static func shortcutsChanged(_ count: Int) -> String {
    count == 1 ? "1 shortcut changed" : "\(count) shortcuts changed"
  }

  static func exportButton(_ count: Int) -> String {
    count == 1 ? "Export 1 Layout…" : "Export \(count) Layouts…"
  }

  /// A file name for these layouts. A slash or a colon cannot be part of one.
  static func fileName(for layouts: [ZoneModel.Layout]) -> String {
    guard layouts.count == 1, let only = layouts.first else { return "Zonewright Layouts" }
    return String(only.name.map { "/:".contains($0) ? "-" : $0 })
  }
}
